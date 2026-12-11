# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/metrics"
require "pym/orchestrator/minimum_miss_rate"

module PokaYokeMutation
  # Checks the lowest miss rate that the red rabbits with no controls and the
  # pending ones allow, and that no result of the pending ones gives a lower one.
  class MinimumMissRateTest < Minitest::Test
    parallelize_me!

    def of(no_controls, pending)
      Orchestrator::MinimumMissRate.new(no_controls:, pending:)
    end

    # The miss rate of each way that the pending red rabbits can end.
    def endings(no_controls, pending)
      uncontrolled = ["NoControls"] * no_controls
      ended = %w[Rejected Timeout FalselyAccepted RuntimeError].repeated_combination(pending)
      ended.filter_map { |statuses| Orchestrator::Metrics.count(uncontrolled + statuses).miss_rate }
    end

    def test_is_the_percentage_of_the_red_rabbits_with_no_controls_among_them_and_the_pending_ones
      assert_in_delta(17.241, of(5, 24).percent, 0.001)
    end

    def test_reads_as_at_least_its_percentage_with_two_decimals
      assert_equal("at least 17.24%", of(5, 24).to_s)
    end

    def test_is_over_a_ceiling_under_it_and_not_over_one_it_equals
      assert_equal([true, false], [of(1, 3).over?(24.99), of(1, 3).over?(25)])
    end

    def test_is_over_a_ceiling_of_zero_unless_every_red_rabbit_has_controls
      assert_equal([false, true], [of(0, 7).over?(0), of(1, 7).over?(0)])
    end

    def test_is_the_lowest_miss_rate_that_any_result_of_the_pending_red_rabbits_gives
      [[0, 3], [1, 4], [3, 2], [2, 0]].each do |no_controls, pending|
        lowest = endings(no_controls, pending).map(&:percent).min

        assert_in_delta(lowest, of(no_controls, pending).percent)
      end
    end
  end
end
