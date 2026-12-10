# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/forkable_runs"

module PokaYokeMutation
  # Checks which red rabbits the fork parent can take, and what the error
  # says about one it can't.
  class ForkableRunsTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    def test_runtime_red_rabbits_each_once_are_forkable
      runs = [sample_run(1), sample_run(2)]

      assert_same(runs, Orchestrator::Isolation::ForkableRuns.new(runs).checked)
    end

    def test_a_static_red_rabbit_is_refused_with_the_reason_it_needs_a_fresh_process
      error = assert_raises(ArgumentError) { Orchestrator::Isolation::ForkableRuns.new([sample_run(2, static: true)]).checked }

      assert_equal(
        "Red rabbit 2 is static, so pym runs it through the poka-yokes in a fresh process, which loads your " \
          "code with the red rabbit active. A child of the fork parent has your code loaded already.",
        error.message
      )
    end
  end
end
