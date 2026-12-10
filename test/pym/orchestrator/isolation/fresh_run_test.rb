# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_run"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/timer"
require "pym/shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  # What a fresh run does with its process: whether it timed out, and what
  # finishing or stopping it leaves behind when something fails along the way:
  # the process ended, its group killed once, and the run's folder deleted,
  # whatever raised, once the run is stopped as the set of runs stops it. A
  # stand-in stands for the process.
  class FreshRunTest < Minitest::Test
    Timer = SharedKernel::Generic::Processes::Timer
    private_constant(:Timer)

    parallelize_me!

    include IsolationStandIns

    # A process that has ended by the time anything asks, unless +running+
    # says it still runs, which fails where a test says: its first `stop`
    # raises `stopping`, or `status` raises `reading`. It notes the calls it
    # gets, and whether the folder stood at each stop.
    class Child
      attr_reader :calls, :folder_stood_at_stop

      def initialize(folder, running: false, stopping: nil, reading: nil)
        @folder = folder
        @running = running
        @failures = { stop: stopping, status: reading }
        @calls = []
      end

      def reap(_seconds = 0)
        nil
      end

      def reaped?
        !@running
      end

      def running?
        @calls << :running?
        @running
      end

      def status
        noted(:status)
        IsolationStandIns::Exit.new(nil, 0)
      end

      def stop
        @folder_stood_at_stop = Dir.exist?(@folder)
        noted(:stop)
      end

      private def noted(call)
        @calls << call
        failure = @failures.delete(call)
        raise(failure) if failure
      end
    end
    private_constant(:Child)

    def setup
      @landed = []
      @folder = Orchestrator::Isolation::FreshFolder.made
      @path = File.dirname(@folder.paths(sample_run(7, static: true)).first)
    end

    def teardown
      @folder.remove
    end

    def fresh(**failure, &landing)
      @child = Child.new(@path, **failure)
      landing ||= -> (_messages, ending) { @landed << ending }
      running_fresh(@folder, @child, Timer.new(30_000), &landing)
    end

    def test_a_finish_that_raises_before_the_landing_kills_the_group_and_deletes_the_folder
      run = fresh(reading: ThreadError)

      assert_raises(ThreadError) { run.finish }
      run.stop

      assert_equal(
        [%i[running? stop status stop], true, false],
        [@child.calls, @child.folder_stood_at_stop, Dir.exist?(@path)]
      )
    end

    def test_a_finish_whose_kill_raises_leaves_the_kill_to_the_stop_before_the_folder_goes
      run = fresh(stopping: ThreadError)

      assert_raises(ThreadError) { run.finish }
      run.stop

      assert_equal(
        [%i[running? stop stop], true, false],
        [@child.calls, @child.folder_stood_at_stop, Dir.exist?(@path)]
      )
    end

    def test_a_signal_while_a_finish_ends_the_process_leaves_the_process_to_stop_before_the_folder_goes
      run = fresh(running: true, stopping: Interrupt)

      assert_raises(Interrupt) { run.finish }
      run.stop

      assert_equal(
        [%i[running? stop stop], true, false],
        [@child.calls, @child.folder_stood_at_stop, Dir.exist?(@path)]
      )
    end

    def test_a_finish_that_lands_ends_the_process_once_and_leaves_no_folder
      fresh.finish

      assert_equal([%i[running? stop status], 1, false], [@child.calls, @landed.size, Dir.exist?(@path)])
    end

    def test_a_process_still_running_when_its_run_finishes_timed_out_and_one_that_ended_did_not
      timed_out = [true, false].map do |running|
        landed = []
        run = running_fresh(@folder, Child.new(@path, running:), Timer.new(30_000)) do |_, ending|
          landed << ending
        end
        run.finish
        landed.first.timed_out
      end

      assert_equal([true, false], timed_out)
    end

    def test_a_landing_that_raises_stops_nothing_again_and_leaves_no_folder
      run = fresh { raise(ThreadError) }

      assert_raises(ThreadError) { run.finish }
      run.stop

      assert_equal([%i[running? stop status], false], [@child.calls, Dir.exist?(@path)])
    end

    def test_a_stop_whose_process_fails_to_end_still_deletes_the_folder
      run = fresh
      @child.define_singleton_method(:stop) { raise(ThreadError) }

      assert_raises(ThreadError) { run.stop }
      refute(Dir.exist?(@path))
    end

    def test_a_stop_after_a_finish_that_landed_stops_nothing_again
      fresh.tap(&:finish).stop

      assert_equal(%i[running? stop status], @child.calls)
    end

    def test_a_stop_ends_the_process_once_and_deletes_the_folder
      fresh.tap(&:stop).stop

      assert_equal([[:stop], false], [@child.calls, Dir.exist?(@path)])
    end
  end
end
