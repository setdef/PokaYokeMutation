# frozen_string_literal: true

require_relative("fixtures/lean_ruby")
require_relative("support/child_run")
require_relative("support/heartbeat")
require_relative("support/locked_gems")
require_relative("test_helper")
require "rbconfig"
require "tmpdir"

# What a process of a run tells a test that watches the run, in the file that
# it writes for its CPU time (see Heartbeat).
class HeartbeatTest < Minitest::Test
  parallelize_me!

  # Uses CPU for a second and waits until its file says so, which a fault
  # that stops the beats leaves it doing until the run's progress ends it.
  BUSY = <<~RUBY.freeze
    path = File.join(ENV.fetch("#{Heartbeat::FOLDER}"), "beat-\#{Process.pid}")
    clock = Process::CLOCK_PROCESS_CPUTIME_ID
    started = Process.clock_gettime(clock)
    nil while Process.clock_gettime(clock) - started < 1
    sleep(0.1) until File.exist?(path) && Float(File.read(path), exception: false).to_f >= 1
    print("beat")
  RUBY
  # Uses CPU for 0.2 seconds, waits until its file says that a beat came
  # after that, uses 5 milliseconds more, and then waits for 1.2 seconds, more
  # than two beats, looking at its file every tenth of a second. It prints
  # whether each value that the file held then is at least 20 milliseconds
  # more than the one before, and skips a read that finds no whole number.
  # Windows adds CPU time to a process in steps of about 16 milliseconds, so
  # a process that waits can gain two steps and rightly write again. A
  # process that the heartbeat never loaded in never gets the first beat,
  # which a fault leaves it waiting for until the run's progress ends it.
  IDLE = <<~RUBY.freeze
    path = File.join(ENV.fetch("#{Heartbeat::FOLDER}"), "beat-\#{Process.pid}")
    clock = Process::CLOCK_PROCESS_CPUTIME_ID
    started = Process.clock_gettime(clock)
    nil while Process.clock_gettime(clock) - started < 0.2
    used = Process.clock_gettime(clock)
    sleep(0.1) until File.exist?(path) && Float(File.read(path), exception: false).to_f >= used
    beats = [Float(File.read(path))]
    started = Process.clock_gettime(clock)
    nil while Process.clock_gettime(clock) - started < 0.005
    12.times do
      sleep(0.1)
      beat = Float(File.read(path), exception: false)
      beats << beat if beat && beat != beats.last
    end
    print(beats.each_cons(2).all? { |before, after| after - before >= 0.02 })
  RUBY
  private_constant(:BUSY, :IDLE)

  def test_a_process_that_works_writes_the_cpu_time_it_has_used
    assert_equal("beat", printed(BUSY))
  end

  def test_a_process_writes_again_only_after_it_has_used_20_milliseconds_more
    assert_equal("true", printed(IDLE))
  end

  def test_a_run_whose_two_streams_are_one_gets_the_heartbeat_too
    Dir.mktmpdir("pym-heartbeat-") do |folder|
      out, = ChildRun.capture2e_in(folder, {}, [RbConfig.ruby, "-e", BUSY])

      assert_equal("beat", out)
    end
  end

  def test_a_run_gives_a_ruby_option_of_its_own_after_the_heartbeat
    Dir.mktmpdir("pym-heartbeat-") do |folder|
      environment = { RUBYOPT: "-W0" }.transform_keys(&:to_s)
      out, = ChildRun.capture3_in(folder, environment, [*LeanRuby::COMMAND, "-e", "print(ENV.fetch('RUBYOPT'))"])

      # The RUBYOPT that LockedGems gives with its RUBYLIB comes between.
      assert_equal(["-r#{Heartbeat::NAME}", LockedGems.environment["RUBYOPT"], "-W0"].compact.join(" "), out)
    end
  end

  def test_a_run_gives_the_folders_of_its_own_after_the_one_of_the_heartbeat
    Dir.mktmpdir("pym-heartbeat-") do |folder|
      environment = { RUBYLIB: File.join(folder, "mine") }.transform_keys(&:to_s)
      out, = ChildRun.capture3_in(folder, environment, [*LeanRuby::COMMAND, "-e", "print(ENV.fetch('RUBYLIB'))"])
      beats, mine = out.split(File::PATH_SEPARATOR)

      assert_equal(["with spaces", File.join(folder, "mine")], [File.basename(beats), mine])
    end
  end

  private def printed(program)
    Dir.mktmpdir("pym-heartbeat-") do |folder|
      ChildRun.capture3_in(folder, {}, [RbConfig.ruby, "-e", program]).first
    end
  end
end
