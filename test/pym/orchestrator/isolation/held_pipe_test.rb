# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/watch_stand_ins")
require "fileutils"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_watches"
require "pym/project_process/child_watch"
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/timer"
require "pym/shared_kernel/generic/processes/watches"
require "tmpdir"

module PokaYokeMutation
  # A run's process that ended while a process it started still holds its
  # pipe, as a server that a test starts holds the pipe it inherited. The pipe
  # then ends only when that process does, so a run would wait for its time
  # limit, or before its first test for its whole time to start. Both
  # adapters' watches reap the run's process on every look instead. The first
  # tests own time, with stand-ins for the processes and the wait; the last
  # runs real processes.
  class HeldPipeTest < Minitest::Test
    include IsolationStandIns
    include WatchStandIns

    parallelize_me!

    # `IO`'s select on the test's clock, where no pipe is ever ready: each
    # wait moves the clock on by its timeout.
    class Idle
      def initialize(clock)
        @clock = clock
      end

      def select(_readers, _writers, _errors, timeout)
        @clock.advance(timeout)
        nil
      end
    end
    private_constant(:Idle)

    def held_process
      scripted_process.tap { |made| made.finish(holding: true) }
    end

    def test_a_forked_child_that_ended_before_its_first_poka_yoke_ends_at_the_next_wait
      # A second to start bounds the wait to a second of the real clock, and
      # the test's clock stands still, so the time to start never runs out.
      child = held_process
      timer = SharedKernel::Generic::Processes::Timer.new(30_000, 1, clock:)
      set = SharedKernel::Generic::Processes::Watches.new
      set.add(ProjectProcess::ChildWatch.new(:quiet, child, child.reader, timer, ended_errors) { nil })
      _, ended = set.wait([])

      assert_equal([:quiet], ended.map(&:first))
    end

    def test_a_fresh_process_that_ended_before_its_first_poka_yoke_lands_at_the_next_wake
      set = Orchestrator::Isolation::FreshWatches.new(Idle.new(clock))
      endings = landed(set) { |landing| fresh_on_clock(held_process, &landing) }

      assert_equal([[[0, false]], 100.1], [endings, clock.call.round(1)])
    end

    def test_a_real_fresh_process_lands_long_before_its_time_to_start
      # The process that holds the pipe writes its process ID outside the run's
      # folder, which the landing deletes, so the test can end it.
      held = File.join(Dir.mktmpdir, "held")
      holder = "Process.spawn(*#{LeanRuby::COMMAND.inspect}, '-e', 'sleep(30)')"
      child, reader = scripted_child("File.write(#{held.dump}, #{holder}.to_s); exit!(3)")

      assert_equal([[3, false]], landed_within(10, child, reader))
    ensure
      end_process(Integer(File.read(held))) if File.exist?(held)
      FileUtils.remove_entry(File.dirname(held), true)
    end

    private def fresh_on_clock(child, &)
      output = SharedKernel::Generic::Processes::OutputPipe.new(child.reader)
      timer = SharedKernel::Generic::Processes::Timer.new(30_000, clock:)
      running_fresh(Orchestrator::Isolation::FreshFolder.made, child, timer, output:, &)
    end

    private def landed_within(seconds, child, reader)
      folder = Orchestrator::Isolation::FreshFolder.made
      output = SharedKernel::Generic::Processes::OutputPipe.new(reader)
      timer = SharedKernel::Generic::Processes::Timer.new(30_000, 20)
      endings = landed(Orchestrator::Isolation::FreshWatches.new) do |landing|
        running_fresh(folder, child, timer, output:, &landing)
      end
      endings.map { |ending| ending if timer.elapsed_ms < seconds * 1000 }
    end

    private def landed(set)
      endings = []
      set.add(yield(-> (_messages, ending) { endings << [ending.exit_status, ending.timed_out] }))
      set.finish until set.empty?
      endings
    end
  end
end
