# frozen_string_literal: true

require_relative("../../support/sample_plan")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that each red rabbit test's hit limit is StrykerJS's: 100 times the number of times
  # the green rabbit test ran its red rabbit's site, when the green rabbit test counted them.
  class PlanHitLimitTest < Minitest::Test
    parallelize_me!

    include SamplePlan

    def limit(id, hit_counts)
      plan_of([red_rabbit(id)], green_rabbit_test(hit_counts:)).runs.first.hit_limit
    end

    def test_a_runtime_limit_is_a_hundred_times_the_count
      assert_equal(700, limit(3, { 3 => 7 }))
    end

    def test_a_red_rabbit_that_the_green_rabbit_test_never_counted_has_no_limit
      assert_nil(limit(3, { 6 => 7 }))
    end

    def test_a_static_red_rabbit_has_no_limit
      assert_nil(limit(5, { 5 => 7 }))
    end
  end
end
