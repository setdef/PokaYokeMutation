# frozen_string_literal: true

require_relative("../../../../support/progress_run")
require "pym/orchestrator/reporters/progress/tally"

module PokaYokeMutation
  class ProgressTallyTest < Minitest::Test
    parallelize_me!

    def tally(weights = { 1 => 30.0, 2 => 10.0 })
      Orchestrator::Reporters::Progress::Tally.new(weights)
    end

    def record(tally, id, status)
      tally.record(ProgressRun.red_rabbit_test_completed(id, status).result)
    end

    def test_counts_the_completed_red_rabbit_tests_and_those_falsely_accepted_or_timed_out
      counted = tally({ 1 => 1.0, 2 => 1.0, 3 => 1.0, 4 => 1.0 })
      %w[FalselyAccepted Timeout Rejected FalselyAccepted].each_with_index do |status, index|
        record(counted, index + 1, status)
      end

      assert_equal([4, 4, 2, 1], [counted.red_rabbits, counted.completed, counted.falsely_accepted, counted.timed_out])
    end

    def test_counts_nothing_for_a_red_rabbit_that_the_run_does_not_run_through_the_poka_yokes
      counted = tally

      assert_equal([nil, 0, 0.0], [record(counted, 9, "FalselyAccepted"), counted.completed, counted.fraction])
    end

    def test_the_work_done_is_the_weight_of_the_completed_red_rabbit_tests_over_all_the_weights
      counted = tally
      record(counted, 1, "Rejected")

      assert_in_delta(0.75, counted.fraction)
    end

    def test_every_red_rabbit_weighs_the_same_when_every_weight_is_zero
      counted = tally({ 1 => 0.0, 2 => 0.0 })
      record(counted, 1, "Rejected")

      assert_in_delta(0.5, counted.fraction)
    end

    def test_the_work_is_all_done_when_every_red_rabbit_test_is_completed_whatever_the_order_of_the_sums
      weights = { 1 => 0.1, 2 => 0.2, 3 => 0.3 }
      counted = tally(weights)
      [3, 1, 2].each { |id| record(counted, id, "Rejected") }

      assert_in_delta(1.0, counted.fraction)
    end

    def test_estimates_the_time_left_from_the_time_per_weight_so_far
      counted = tally
      record(counted, 1, "Rejected")

      assert_equal(20, counted.seconds_left(60.9))
    end

    def test_gives_the_whole_percent_and_the_times
      counted = tally
      record(counted, 1, "Rejected")

      assert_equal([75, "elapsed: ~1m, remaining: <1m"], [counted.percent, counted.times(61.0)])
    end

    def test_has_no_estimate_before_any_work_is_done
      assert_nil(tally.seconds_left(60.0))
    end

    def test_has_no_estimate_when_no_work_is_left
      counted = tally
      record(counted, 1, "Rejected")
      record(counted, 2, "Rejected")

      assert_nil(counted.seconds_left(60.0))
    end

    def test_has_no_estimate_when_the_time_left_rounds_down_to_less_than_a_second
      counted = tally
      record(counted, 1, "Rejected")

      assert_nil(counted.seconds_left(2.0))
      assert_equal("elapsed: <1m, remaining: n/a", counted.times(2.0))
    end
  end
end
