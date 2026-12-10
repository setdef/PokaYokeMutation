# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "pym/orchestrator/isolation/messages"
require "pym/orchestrator/verdict"
require "pym/shared_kernel/generic/processes/ending"

module PokaYokeMutation
  # Checks that no verification stores a `RuntimeError`, whether a signal stops
  # it or it ends. A service that signals every process of a job ends the
  # processes of the red rabbit tests in flight, and a test runner that turns
  # the signal into an exit makes the process end as any process that a red
  # rabbit crashes does, so the result gives no sign of the signal. The next
  # verification runs those red rabbits through the poka-yokes again.
  class StoreDoubtTest < Minitest::Test
    Ending = SharedKernel::Generic::Processes::Ending
    private_constant(:Ending)

    parallelize_me!

    include SampleValues
    include StoreRun

    # Gives its results to the block, as the isolation adapters do, and then
    # raises the signal's exception when it has one, as a signal ends the run.
    class Runs < StoreRun::RedRabbitTests
      def initialize(results, stop = nil)
        super(results)
        @stop = stop
      end

      def run_all(runs, &)
        super
        raise(@stop) if @stop
      end
    end

    def runs
      [7, 8, 9].map { |id| red_rabbit_test.with(red_rabbit: red_rabbit.with(id:)) }
    end

    def rejected(*positions)
      positions.map { |position| red_rabbit_result.with(red_rabbit: runs[position].red_rabbit) }
    end

    # The result of the second red rabbit test, whose process exited with
    # status 1 before any poka-yoke had a result.
    def crashed
      ending = Ending.new(exit_status: 1, signal: nil, timed_out: false, duration_ms: 5.0, errors: "")
      Orchestrator::Verdict.new(runs[1], Orchestrator::Isolation::Messages.new([]), ending).result
    end

    # The IDs of the red rabbits that a later verification, with nothing
    # changed, runs through the poka-yokes.
    def tested_next
      later = RedRabbitTests.new(rejected(0, 1, 2))
      @store.recall(runs, evidence).run_all(runs, later) { nil }
      later.given.to_a.map(&:red_rabbit_id)
    end

    def test_a_run_that_a_signal_stops_stores_no_runtime_error_and_the_next_run_runs_its_red_rabbit_again
      stopped = Runs.new([*rejected(0), crashed], Interrupt)
      assert_raises(Interrupt) { @store.recall(runs, evidence).run_all(runs, stopped) { nil } }

      assert_equal([8, 9], tested_next)
    end

    def test_a_run_that_ends_stores_no_runtime_error_and_the_next_run_runs_its_red_rabbit_again_and_reuses_the_rest
      @store.recall(runs, evidence).run_all(runs, Runs.new([*rejected(0), crashed, *rejected(2)])) { nil }

      assert_equal([8], tested_next)
    end

    def test_a_run_that_a_signal_stops_after_runtime_errors_alone_stores_nothing
      assert_raises(Interrupt) { @store.recall(runs, evidence).run_all(runs, Runs.new([crashed], Interrupt)) { nil } }

      refute_path_exists(path)
    end
  end
end
