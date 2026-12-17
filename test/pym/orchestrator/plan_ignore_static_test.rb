# frozen_string_literal: true

require_relative("../../support/sample_plan")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that with ignore-static the plan gives a static red rabbit that no
  # poka-yoke reached the status Ignored, with its reason and no red rabbit test,
  # and plans one that a poka-yoke reached as it plans a red rabbit that isn't
  # static: through its controls, in a process that has loaded the project.
  class PlanIgnoreStaticTest < Minitest::Test
    parallelize_me!

    include SamplePlan

    REASON = "This red rabbit is in code that runs once, when Ruby loads its file, and ignore-static is on, so pym " \
      "doesn't run it through your poka-yokes."
    private_constant(:REASON)

    def test_a_static_red_rabbit_that_no_poka_yoke_reached_is_ignored_with_its_reason
      plan = plan_of([red_rabbit(1)], green_rabbit_test, ignoring)

      ignored = Orchestrator::RedRabbitResult.unrun(red_rabbit(1), "Ignored", REASON, static: true)

      assert_equal([[], [ignored]], [plan.runs, plan.unrun])
    end

    def test_a_static_red_rabbit_that_a_poka_yoke_reached_runs_through_its_controls_and_is_not_static
      run = plan_of([red_rabbit(5)], green_rabbit_test, ignoring).runs.first

      assert_equal([false, [BULK], [BULK]], [run.static, run.poka_yoke_ids, run.controls])
    end

    def test_a_static_red_rabbit_that_only_a_skipped_poka_yoke_reached_is_ignored
      green_rabbit_test = green_rabbit_test(results: [result(LATER, 2.0, "skipped")], buckets: { LATER => [1] })

      plan = plan_of([red_rabbit(1)], green_rabbit_test, ignoring)

      assert_equal([[], ["Ignored"]], [plan.runs, plan.unrun.map(&:status)])
    end

    def test_a_red_rabbit_that_is_not_static_runs_as_it_does_without_the_option
      assert_equal(plan_of([red_rabbit(3)]).runs, plan_of([red_rabbit(3)], green_rabbit_test, ignoring).runs)
    end

    def test_a_red_rabbit_that_no_poka_yoke_reached_has_no_controls_whatever_the_option_holds
      assert_equal(["NoControls"], plan_of([red_rabbit(9)], green_rabbit_test, ignoring).unrun.map(&:status))
    end

    def test_the_ignored_static_red_rabbits_come_between_those_of_a_file_loaded_before_the_hook_and_the_others
      paths = { "lib/shop/version.rb": "/app/lib/shop/version.rb" }.transform_keys(&:to_s)
      early = red_rabbit(2, "lib/shop/version.rb")
      green_rabbit_test = green_rabbit_test(files_loaded_before_hook: [paths.values.first])

      plan = plan_of([red_rabbit(9), red_rabbit(1), early], green_rabbit_test, ignoring, paths)

      statuses = plan.unrun.map { |result| [result.red_rabbit.id, result.status] }

      assert_equal([[2, "Ignored"], [1, "Ignored"], [9, "NoControls"]], statuses)
    end

    private def ignoring
      Orchestrator::Configure::Config.new(scope: [], test_runner: "minitest", ignore_static: true)
    end
  end
end
