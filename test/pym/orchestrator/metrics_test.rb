# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/metrics"

module PokaYokeMutation
  # Checks the counts and the miss rates: what each status adds to, which red
  # rabbits a miss rate counts, and how a miss rate reads with nothing to
  # count.
  class MetricsTest < Minitest::Test
    parallelize_me!

    # The metrics of as many red rabbits of each status as `given` holds.
    def of(**given)
      Orchestrator::Metrics.count(given.flat_map { |status, count| [status.to_s] * count })
    end

    def test_counts_the_red_rabbits_of_each_status_and_none_of_a_status_that_none_has
      counted = Orchestrator::Metrics.count(%w[Rejected Timeout Rejected])

      assert_equal([2, 1, 0], %w[Rejected Timeout Ignored].map { |status| counted.of(status) })
    end

    def test_refuses_a_status_it_does_not_count
      error = assert_raises(ArgumentError) { Orchestrator::Metrics.count(["Survived"]) }

      assert_includes(error.message, "unknown red rabbit status \"Survived\"")
    end

    def test_measures_the_missed_share_of_the_red_rabbits_that_could_be_missed
      assert_in_delta(50.0, of(Rejected: 1, Timeout: 1, FalselyAccepted: 1, NoControls: 1).miss_rate.percent)
    end

    def test_measures_the_controlled_miss_rate_by_leaving_out_the_red_rabbits_with_no_controls
      counted = of(Rejected: 1, Timeout: 1, FalselyAccepted: 1, NoControls: 1)

      assert_in_delta(33.333, counted.controlled_miss_rate.percent, 0.001)
    end

    def test_leaves_the_invalid_and_ignored_red_rabbits_out_of_both_miss_rates
      counted = of(Rejected: 1, FalselyAccepted: 1, RuntimeError: 5, CompileError: 5, Ignored: 5)

      assert_equal([50.0, 50.0], [counted.miss_rate.percent, counted.controlled_miss_rate.percent])
    end

    def test_has_no_miss_rate_when_no_red_rabbit_could_be_missed
      nothing = of(CompileError: 2, Ignored: 1)

      assert_equal([nil, nil], [nothing.miss_rate, nothing.controlled_miss_rate])
    end

    def test_keeps_the_misses_and_the_detected_red_rabbits_of_each_miss_rate
      counted = of(Rejected: 1, Timeout: 1, FalselyAccepted: 1, NoControls: 1, RuntimeError: 5, Ignored: 5)

      assert_equal(
        [Orchestrator::MissRate.new(misses: 2, detected: 2), Orchestrator::MissRate.new(misses: 1, detected: 2)],
        [counted.miss_rate, counted.controlled_miss_rate]
      )
    end

    def test_has_a_minimum_miss_rate_of_the_red_rabbits_with_no_controls_and_the_pending_ones
      counted = of(NoControls: 5, Pending: 24, CompileError: 2, Ignored: 3)

      assert_equal(Orchestrator::MinimumMissRate.new(no_controls: 5, pending: 24), counted.minimum_miss_rate)
    end

    def test_has_no_minimum_miss_rate_when_no_red_rabbit_is_pending_or_has_no_controls
      assert_nil(of(CompileError: 2, Ignored: 1).minimum_miss_rate)
    end

    def test_misses_all_of_the_red_rabbits_with_no_controls_when_no_red_rabbit_has_controls
      assert_equal(Orchestrator::MissRate.new(misses: 2, detected: 0), of(NoControls: 2).controlled_miss_rate)
    end
  end
end
