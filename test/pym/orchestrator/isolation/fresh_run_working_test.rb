# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_run/working"
require "pym/shared_kernel/generic/processes/ending"
require "pym/shared_kernel/generic/processes/timer"

module PokaYokeMutation
  # A red rabbit test in a worker started ahead: done once the worker has rung
  # and the test's results file ends with the end of the test, or once the
  # worker ended or the test passed its time limit. A stand-in stands for the
  # worker.
  class FreshRunWorkingTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    Timer = SharedKernel::Generic::Processes::Timer
    private_constant(:Timer)

    # A worker that has rung or not, and notes what happens to it.
    class Worker
      attr_reader :calls

      def initialize(rung)
        @rung = rung
        @calls = []
      end

      def outputs
        []
      end

      def take(_ready)
        nil
      end

      def rung?
        @rung
      end

      def reaped?
        false
      end

      def open?
        true
      end

      def tail
        "the end of standard error"
      end

      def rest
        @calls << :rest
        self
      end

      def ended(timer)
        @calls << :ended
        SharedKernel::Generic::Processes::Ending.new(
          exit_status: nil, signal: "KILL", timed_out: true, duration_ms: timer.elapsed_ms, errors: ""
        )
      end

      def stop
        @calls << :stop
      end
    end
    private_constant(:Worker)

    def setup
      super
      @folder = Orchestrator::Isolation::FreshFolder.made
      @results = @folder.paths(sample_run(7))[1]
    end

    def teardown
      @folder.remove
    end

    def working(worker, lines, timer = Timer.new(5_000))
      File.binwrite(@results, lines.sum("") { |line| "#{JSON.generate(line)}\n" }) if lines
      Orchestrator::Isolation::FreshRun::Working.new(@folder, worker, timer)
    end

    def landed(stage)
      landing = []
      rested = stage.reap.land(-> (_messages, ending) { landing << ending })
      [landing.first.to_h.slice(:exit_status, :timed_out, :errors), rested]
    end

    def test_a_red_rabbit_test_that_its_worker_rang_for_and_whose_results_end_ends_cleanly_and_rests_the_worker
      worker = Worker.new(true)
      stage = working(worker, [{ ended: true }])
      ending, rested = landed(stage)

      assert_equal([true, [:rest]], [stage.done?, worker.calls])
      expected = { exit_status: 0, timed_out: false, errors: "the end of standard error" }

      assert_equal([expected, worker], [ending, rested])
    end

    def test_a_ring_before_the_results_end_is_no_end
      refute_predicate(working(Worker.new(true), []), :done?)
    end

    def test_a_ring_before_the_results_file_exists_is_no_end
      refute_predicate(working(Worker.new(true), nil), :done?)
    end

    def test_a_resting_worker_stops_with_the_red_rabbit_test_that_never_landed
      worker = Worker.new(true)
      working(worker, [{ ended: true }]).reap.stop

      assert_equal(%i[rest stop], worker.calls)
    end

    def test_results_that_end_without_a_ring_are_not_looked_at_yet
      refute_predicate(working(Worker.new(false), [{ ended: true }]), :done?)
    end

    def test_a_red_rabbit_test_past_its_time_limit_ends_its_worker
      worker = Worker.new(false)
      stage = working(worker, [], Timer.new(0, 0))
      ending, rested = landed(stage)

      assert_equal([true, [:ended], nil], [stage.done?, worker.calls, rested])
      assert(ending[:timed_out])
    end
  end
end
