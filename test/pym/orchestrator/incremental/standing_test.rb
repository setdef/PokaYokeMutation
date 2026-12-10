# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/standing"
require "pym/orchestrator/incremental/stored_result"

module PokaYokeMutation
  # Checks which stored results stand after a change to the test files: a
  # result stands when its red rabbit is a runtime red rabbit that no changed
  # poka-yoke reaches, and the result fits its red rabbit test.
  class StandingTest < Minitest::Test
    parallelize_me!

    include SampleValues

    # Stands for PokaYokeChanges: says that the tests it is given reach a change
    # when one of them is among `changed`.
    Changes = Data.define(:changed) do
      def reach?(poka_yoke_ids)
        poka_yoke_ids.intersect?(changed)
      end
    end

    private_constant(:Changes)

    def stored(result)
      Orchestrator::Incremental::StoredResult.new(stored_at: "2026-12-01T09:14:03Z", result:)
    end

    def standing(run, result, changed: [])
      Orchestrator::Incremental::Standing.new([stored(result)], Changes.new(changed), [run])
    end

    def test_a_runtime_red_rabbit_that_no_changed_poka_yoke_reaches_stands
      kept = standing(red_rabbit_test, red_rabbit_result).kept

      assert_equal([red_rabbit_result], kept.map(&:result))
    end

    def test_a_runtime_red_rabbit_that_a_changed_poka_yoke_reaches_is_run_through_the_poka_yokes
      standing = standing(red_rabbit_test, red_rabbit_result, changed: red_rabbit_test.poka_yoke_ids)

      assert_equal([[], [red_rabbit_test]], [standing.kept, standing.rest])
    end

    def test_a_static_red_rabbit_is_run_though_no_changed_poka_yoke_is_among_the_poka_yokes_that_its_run_runs
      # The test that a deleted test file had is no test of this run.
      run = red_rabbit_test.with(static: true, controls: [])
      timed_out = red_rabbit_result(status: "Timeout")
      result = timed_out.with(static: true, controls: [], rejected_by: [], poka_yokes_completed: 0)
      standing = standing(run, result, changed: ["Shop::DeletedTest#test_rate"])

      assert_equal([[], [run]], [standing.kept, standing.rest])
    end

    def test_a_stored_result_that_does_not_fit_its_run_is_run_again
      standing = standing(red_rabbit_test, red_rabbit_result(status: "NoControls"))

      assert_equal([[], [red_rabbit_test]], [standing.kept, standing.rest])
    end
  end
end
