# frozen_string_literal: true

require_relative("../../support/tied_miss_rates")
require_relative("../../test_helper")
require "pym/orchestrator/miss_rate"

module PokaYokeMutation
  # Checks the percentage of a miss rate and its comparison with a ceiling,
  # which uses whole numbers so that a miss rate equal to a ceiling never
  # lands on the wrong side of it.
  class MissRateTest < Minitest::Test
    parallelize_me!

    def of(misses, total)
      Orchestrator::MissRate.new(misses:, detected: total - misses)
    end

    def rates_of_300_or_fewer
      (1..300).flat_map { |total| (0..total).map { |misses| of(misses, total) } }
    end

    def hundredths_near_a_tie(rate)
      tie = Rational(rate.misses * 10_000, rate.opportunities)
      return [] unless tie.denominator == 1

      nearby = (-1..1).map { |step| Integer(tie) + step }
      nearby.grep(0..10_000)
    end

    def misplaced?(rate, hundredths)
      exactly_over = Rational(rate.misses * 100, rate.opportunities) > Rational(hundredths, 100)
      rate.over?(hundredths / 100.0) != exactly_over
    end

    def test_is_the_percentage_of_the_red_rabbits_that_could_be_missed_that_the_poka_yokes_missed
      assert_in_delta(25.0, of(1, 4).percent)
    end

    def test_reads_as_its_percentage_with_two_decimals
      assert_equal("33.33%", of(1, 3).to_s)
    end

    def test_counts_the_misses_and_the_detected_red_rabbits_as_the_opportunities
      assert_equal(7, Orchestrator::MissRate.new(misses: 3, detected: 4).opportunities)
    end

    TiedMissRates.each_test(self, "is_not_over_a_ceiling_it_equals") { |rate, ceiling| refute(rate.over?(ceiling)) }

    def test_is_over_a_ceiling_under_it_and_not_over_a_ceiling_over_it
      assert_equal([true, false], [of(1, 3).over?(33.33), of(1, 3).over?(33.34)])
    end

    def test_reads_a_decimal_ceiling_as_it_is_written_not_as_its_nearest_float
      assert_equal([false, true], [of(1, 1000).over?(0.1), of(2, 1000).over?(0.1)])
    end

    def test_is_over_a_ceiling_of_zero_unless_none_is_missed_and_never_over_one_hundred
      assert_equal([false, true, false], [of(0, 7).over?(0), of(1, 7).over?(0), of(7, 7).over?(100)])
    end

    def test_reads_a_whole_ceiling_the_same_as_an_integer_and_as_a_float
      assert_equal([false, false], [of(7, 25).over?(28), of(7, 25).over?(28.0)])
    end

    def test_agrees_with_exact_arithmetic_on_every_tie_of_up_to_300_red_rabbits_at_each_two_decimal_ceiling
      pairs = rates_of_300_or_fewer.flat_map { |rate| hundredths_near_a_tie(rate).map { |ceiling| [rate, ceiling] } }

      assert_empty(pairs.select { |rate, hundredths| misplaced?(rate, hundredths) })
    end

    def test_reads_a_ceiling_in_exponent_form_as_it_is_written
      assert_equal([false, true], [of(1, 10_000_000).over?(1e-05), of(2, 10_000_000).over?(1e-05)])
    end
  end
end
