# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/orchestrator/test_runner_advice"

module PokaYokeMutation
  # What the fork adapter does with tests of one red rabbit, more than once: a
  # parent tells the red rabbit tests in flight apart by their red rabbits' IDs.
  class ForkPerRunRepeatedRunsTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    def test_the_adapter_refuses_two_runs_of_one_red_rabbit_before_it_runs_any
      results = []
      runs = [sample_run(1), sample_run(2), sample_run(1)]
      error = assert_raises(ArgumentError) { Orchestrator::Isolation::ForkPerRun.new("/cache", advice: Orchestrator::TestRunnerAdvice).run_all(runs) { |result| results << result } }

      assert_equal(
        "Red rabbit 1 appears more than once among the red rabbits for the fork parent, " \
          "and the fork parent tells its children apart by red rabbit ID.",
        error.message
      )
      assert_empty(results)
    end
  end
end
