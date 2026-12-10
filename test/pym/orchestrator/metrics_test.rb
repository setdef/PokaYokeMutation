# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/metrics"

module PokaYokeMutation
  # Checks the counts and the miss rates: what each status adds to, which red
  # rabbits a miss rate counts, and how a miss rate reads with nothing to
  # count.
  class MetricsTest < Minitest::Test
    parallelize_me!

    NONE = {
      rejected: 0,
      timeout: 0,
      falsely_accepted: 0,
      no_controls: 0,
      runtime_errors: 0,
      compile_errors: 0,
      ignored: 0,
    }.freeze
    private_constant(:NONE)

    def of(**given)
      Orchestrator::Metrics.new(**NONE, **given)
    end

    def test_counts_the_red_rabbits_of_each_status
      statuses = %w[Rejected Rejected Timeout FalselyAccepted NoControls RuntimeError CompileError Ignored]
      counted = Orchestrator::Metrics.count(statuses)
      each_one = { falsely_accepted: 1, no_controls: 1, runtime_errors: 1, compile_errors: 1, ignored: 1 }

      assert_equal(of(rejected: 2, timeout: 1, **each_one), counted)
    end

    def test_refuses_a_status_it_does_not_count
      error = assert_raises(ArgumentError) { Orchestrator::Metrics.count(["Pending"]) }

      assert_includes(error.message, "unknown red rabbit status \"Pending\"")
    end

    def test_measures_the_missed_share_of_the_red_rabbits_that_could_be_missed
      assert_in_delta(50.0, of(rejected: 1, timeout: 1, falsely_accepted: 1, no_controls: 1).miss_rate.percent)
    end

    def test_measures_the_controlled_miss_rate_by_leaving_out_the_red_rabbits_with_no_controls
      counted = of(rejected: 1, timeout: 1, falsely_accepted: 1, no_controls: 1)

      assert_in_delta(33.333, counted.controlled_miss_rate.percent, 0.001)
    end

    def test_leaves_the_invalid_and_ignored_red_rabbits_out_of_both_miss_rates
      counted = of(rejected: 1, falsely_accepted: 1, runtime_errors: 5, compile_errors: 5, ignored: 5)

      assert_equal([50.0, 50.0], [counted.miss_rate.percent, counted.controlled_miss_rate.percent])
    end

    def test_has_no_miss_rate_when_no_red_rabbit_could_be_missed
      nothing = of(compile_errors: 2, ignored: 1)

      assert_equal([nil, nil], [nothing.miss_rate, nothing.controlled_miss_rate])
    end

    def test_keeps_the_misses_and_the_detected_red_rabbits_of_each_miss_rate
      counted = of(rejected: 1, timeout: 1, falsely_accepted: 1, no_controls: 1, runtime_errors: 5, ignored: 5)

      assert_equal(
        [Orchestrator::MissRate.new(misses: 2, detected: 2), Orchestrator::MissRate.new(misses: 1, detected: 2)],
        [counted.miss_rate, counted.controlled_miss_rate]
      )
    end

    def test_misses_all_of_the_red_rabbits_with_no_controls_when_no_red_rabbit_has_controls
      assert_equal(Orchestrator::MissRate.new(misses: 2, detected: 0), of(no_controls: 2).controlled_miss_rate)
    end

    def test_totals_every_red_rabbit_whatever_its_status
      totals = of(
        rejected: 1,
        timeout: 1,
        falsely_accepted: 1,
        no_controls: 1,
        runtime_errors: 2,
        compile_errors: 3,
        ignored: 9
      )

      assert_equal(18, totals.total)
    end
  end
end
