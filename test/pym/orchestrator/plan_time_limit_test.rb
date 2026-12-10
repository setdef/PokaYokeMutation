# frozen_string_literal: true

require_relative("../../support/sample_plan")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that each red rabbit test's time limit is StrykerJS's: timeoutFactor
  # times the time that its poka-yokes took in the green rabbit test, plus
  # timeoutMS, plus the green rabbit test's time outside the poka-yokes,
  # rounded up to a whole millisecond.
  class PlanTimeLimitTest < Minitest::Test
    Configure = Orchestrator::Configure
    private_constant(:Configure)

    parallelize_me!

    include SamplePlan

    def test_a_runtime_limit_is_the_poka_yokes_time_times_the_factor_plus_timeout_ms_plus_the_overhead
      # 1.5 x (100 + 20) + 5000 + (200 - 100 - 30 - 20)
      assert_equal(5230, plan_of([red_rabbit(3)]).runs.first.timeout_ms)
    end

    def test_a_runtime_limit_counts_only_the_poka_yokes_that_reached_the_red_rabbit
      # 1.5 x 100 + 5000 + 50
      assert_equal(5200, plan_of([red_rabbit(6)]).runs.first.timeout_ms)
    end

    def test_a_static_limit_counts_every_poka_yoke_that_runs
      # 1.5 x 120 + 5000 + 50, though only test_bulk reached it
      assert_equal(5230, plan_of([red_rabbit(5)]).runs.first.timeout_ms)
    end

    def test_a_limit_rounds_up_to_a_whole_millisecond
      config = Configure::Config.new(scope: [], test_runner: "minitest", timeout_ms: 2500.25, timeout_factor: 2.0)

      # 2 x 120 + 2500.25 + 50
      assert_equal(2791, plan_of([red_rabbit(3)], green_rabbit_test, config).runs.first.timeout_ms)
    end

    def test_a_green_rabbit_test_shorter_than_its_poka_yokes_adds_no_overhead
      run = plan_of([red_rabbit(3)], green_rabbit_test(duration_ms: 10.0)).runs.first

      assert_equal(5180, run.timeout_ms)
    end
  end
end
