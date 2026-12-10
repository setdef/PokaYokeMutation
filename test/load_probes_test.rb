# frozen_string_literal: true

require_relative("support/load_probes")
require_relative("test_helper")

# Which probes count as failed, with a stand-in for Process that ends each
# probe the way a test says, on every system.
class LoadProbesTest < Minitest::Test
  parallelize_me!

  # Starts nothing, and ends each probe of a path with the next status that
  # was set for the path, as the statuses of the probes that start for it,
  # one after the other.
  class EndingProcess
    Status = Struct.new(:success?)
    private_constant(:Status)

    # The environment of each probe that started, by path as a symbol.
    attr_reader :environments

    def initialize(statuses)
      @statuses = statuses.transform_values(&:dup)
      @ended = []
      @environments = Hash.new { |environments, path| environments[path] = [] }
    end

    def spawn(environment, *command, **_options)
      path = command.last.to_sym
      @environments[path] << environment
      @ended << Status.new(@statuses[path].shift)
      @ended.size
    end

    def wait2(pid)
      [pid, @ended[pid - 1]]
    end
  end

  # Starts nothing, and never ends a probe until it is killed, as a probe
  # that hangs.
  class HangingProcess
    attr_reader :killed

    def initialize
      @killed = []
      @ended = Thread::Queue.new
    end

    def spawn(*_command, **_options)
      1
    end

    def wait2(pid)
      @ended.pop
      [pid, nil]
    end

    def kill(_signal, pid)
      @killed << pid
      @ended << :ended
    end
  end

  def failed(statuses, process = EndingProcess.new(statuses))
    LoadProbes.new("/root", "script", process).failed(statuses.keys.map(&:to_s))
  end

  def test_a_probe_that_exits_with_success_has_not_failed
    assert_empty(failed(probe: [true]))
  end

  def test_a_probe_that_exits_with_success_does_not_run_again
    process = EndingProcess.new(probe: [true])
    failed({ probe: [true] }, process)

    assert_equal(1, process.environments[:probe].size)
  end

  def test_a_probe_that_exits_without_success_runs_again_with_all_the_gems_of_the_bundle
    process = EndingProcess.new(probe: [false, true])
    failed({ probe: [false, true] }, process)
    starting, all = process.environments[:probe].map { |environment| environment["RUBYLIB"].size }

    assert_operator(starting, :<, all)
  end

  def test_a_probe_that_exits_with_success_when_it_runs_again_has_not_failed
    assert_empty(failed(probe: [false, true]))
  end

  def test_a_probe_that_exits_without_success_when_it_runs_again_has_failed
    assert_equal(["fails"], failed(passes: [true], fails: [false, false]))
  end

  def test_a_probe_that_a_signal_ended_has_failed
    assert_equal(["probe"], failed(probe: [nil, nil]))
  end

  def test_a_probe_that_hangs_fails_the_wait_and_is_killed
    process = HangingProcess.new
    probes = LoadProbes.new("/root", "script", process, stalled: 0.1)
    error = assert_raises(Timeout::Error) { probes.failed(["probe-0"]) }

    assert_equal(
      [["A probe was still running 0.1 seconds after the one before it ended."], [1]],
      [[error.message], process.killed]
    )
  end
end
