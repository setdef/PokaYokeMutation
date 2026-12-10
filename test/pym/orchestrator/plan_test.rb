# frozen_string_literal: true

require_relative("../../support/sample_plan")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that the plan gives each red rabbit NoControls, a static test of
  # every poka-yoke that passed, or a runtime test of the poka-yokes that passed
  # and reached it, and that it refuses a green rabbit test with a bucket for a
  # poka-yoke it has no result for.
  class PlanTest < Minitest::Test
    parallelize_me!

    include SamplePlan

    def test_a_red_rabbit_that_no_poka_yoke_reached_has_no_controls
      plan = plan_of([red_rabbit(9)])

      assert_equal([[], [no_controls(9)]], [plan.runs, plan.unrun])
    end

    def test_a_red_rabbit_that_poka_yokes_reached_runs_those_poka_yokes
      run = plan_of([red_rabbit(3)]).runs.first

      assert_equal([false, [RATE, BULK], [RATE, BULK]], [run.static, run.poka_yoke_ids, run.controls])
    end

    def test_a_static_red_rabbit_runs_every_poka_yoke_that_passed
      run = plan_of([red_rabbit(1)]).runs.first

      assert_equal([true, [RATE, BULK], []], [run.static, run.poka_yoke_ids, run.controls])
    end

    def test_a_static_red_rabbit_that_a_poka_yoke_reached_has_that_poka_yoke_as_its_control
      run = plan_of([red_rabbit(5)]).runs.first

      assert_equal([true, [RATE, BULK], [BULK]], [run.static, run.poka_yoke_ids, run.controls])
    end

    def test_a_red_rabbit_that_only_a_skipped_poka_yoke_reached_has_no_controls
      assert_equal([no_controls(4)], plan_of([red_rabbit(4)]).unrun)
    end

    def test_a_skipped_poka_yoke_is_left_out_of_a_run_and_its_controls
      run = plan_of([red_rabbit(6)]).runs.first

      assert_equal([[RATE], [RATE]], [run.poka_yoke_ids, run.controls])
    end

    def test_a_static_red_rabbit_with_no_poka_yoke_that_passed_has_no_controls
      green_rabbit_test = green_rabbit_test(results: [result(LATER, 2.0, "skipped")], buckets: {}, static_bucket: [1])

      assert_equal([no_controls(1)], plan_of([red_rabbit(1)], green_rabbit_test).unrun)
    end

    def test_the_red_rabbits_keep_their_order
      plan = plan_of([red_rabbit(9), red_rabbit(3), red_rabbit(8), red_rabbit(1)])
      ids = [plan.runs.map(&:red_rabbit), plan.unrun.map(&:red_rabbit)].map { |red_rabbits| red_rabbits.map(&:id) }

      assert_equal([[3, 1], [9, 8]], ids)
    end

    def test_a_bucket_of_a_poka_yoke_with_no_result_stops_the_plan
      gone = %w[a b].map { |name| "Shop::GoneTest#test_#{name}" }
      green_rabbit_test = green_rabbit_test(buckets: { RATE => [3], gone.first => [3], gone.last => [] })

      error = assert_raises(Orchestrator::Plan::Error) { plan_of([red_rabbit(3)], green_rabbit_test) }
      assert_equal(
        'In the green rabbit test, pym recorded the red rabbits whose code "Shop::GoneTest#test_a" and ' \
          '"Shop::GoneTest#test_b" ran, but has no result for those poka-yokes, so it can\'t tell whether they ' \
          "accepted your unchanged code. " \
          "The test runner adapter has a fault: it reported their start without their result.",
        error.message
      )
    end

    private def no_controls(id)
      Orchestrator::RedRabbitResult.new(
        red_rabbit: red_rabbit(id),
        status: "NoControls",
        status_reason: nil,
        rejected_by: [],
        controls: [],
        poka_yokes_completed: nil,
        duration_ms: nil,
        static: false
      )
    end
  end
end
