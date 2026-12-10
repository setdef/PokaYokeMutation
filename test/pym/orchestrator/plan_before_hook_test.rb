# frozen_string_literal: true

require_relative("../../support/sample_plan")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that the plan gives each red rabbit of a file that loaded before the
  # loader's hook the status Ignored, with its reason, and no red rabbit test. A gemspec's
  # version file is such a file: Bundler loads it while it sets up the bundle.
  class PlanBeforeHookTest < Minitest::Test
    parallelize_me!

    include SamplePlan

    REASON = "Ruby loaded this file before pym could build its red rabbits into it, as when Bundler loads it while " \
      "it sets up the project's bundle, so pym can't run this red rabbit through your poka-yokes."
    PATHS = {
      "lib/shop/version.rb": "/app/lib/shop/version.rb",
      "lib/shop/discount.rb": "/app/lib/shop/discount.rb",
    }.transform_keys(&:to_s).freeze
    private_constant(:PATHS, :REASON)

    def test_a_red_rabbit_of_such_a_file_is_ignored_with_its_reason_though_a_poka_yoke_reached_it
      plan = plan_of([version(3)], green_rabbit_test_before_hook, config, PATHS)

      assert_equal([[], [Orchestrator::RedRabbitResult.unrun(version(3), "Ignored", REASON)]], [plan.runs, plan.unrun])
    end

    def test_a_red_rabbit_of_another_file_runs
      plan = plan_of([red_rabbit(3), version(4)], green_rabbit_test_before_hook, config, PATHS)

      assert_equal([[3], [4]], [plan.runs, plan.unrun].map { |list| list.map { |each| each.red_rabbit.id } })
    end

    def test_the_ignored_red_rabbits_come_before_those_that_no_poka_yoke_reached_each_in_the_order_given
      given = [red_rabbit(9), version(5), red_rabbit(8), version(2)]
      plan = plan_of(given, green_rabbit_test_before_hook, config, PATHS)
      statuses = plan.unrun.map { |result| [result.red_rabbit.id, result.status] }

      assert_equal([[5, "Ignored"], [2, "Ignored"], [9, "NoControls"], [8, "NoControls"]], statuses)
    end

    def test_a_red_rabbit_whose_file_has_no_path_is_planned_as_any_other
      plan = plan_of([version(3)], green_rabbit_test_before_hook, config, {})

      assert_equal([3], plan.runs.map { |run| run.red_rabbit.id })
    end

    # The green rabbit test's process reads each path from the cache's index as bytes, so
    # a path with a letter outside ASCII comes back tagged as bytes, where the
    # orchestrator's path for the file is UTF-8.
    def test_a_path_the_green_rabbit_test_gives_as_bytes_is_the_file_that_the_plan_knows_as_text
      plan = plan_of(
        [red_rabbit(3, "lib/caf\u00E9.rb")],
        green_rabbit_test(files_loaded_before_hook: ["/app/lib/caf\u00E9.rb".b]),
        config,
        [["lib/caf\u00E9.rb", "/app/lib/caf\u00E9.rb"]].to_h
      )

      assert_equal([[], ["Ignored"]], [plan.runs, plan.unrun.map(&:status)])
    end

    private def green_rabbit_test_before_hook
      green_rabbit_test(files_loaded_before_hook: ["/app/lib/shop/version.rb"])
    end

    private def version(id)
      red_rabbit(id, "lib/shop/version.rb")
    end
  end
end
