# frozen_string_literal: true

require_relative("../../../../support/tied_miss_rates")
require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/clear_text/zone_style"

module PokaYokeMutation
  # Checks the zone of a miss rate against the miss rates over which the
  # yellow and the red zones start, which compares whole numbers so that a
  # miss rate equal to either isn't over it.
  class ZoneStyleTest < Minitest::Test
    MissRate = Orchestrator::MissRate
    Reporters = Orchestrator::Reporters
    private_constant(:MissRate, :Reporters)

    parallelize_me!

    def of(misses, total)
      MissRate.new(misses:, detected: total - misses)
    end

    def test_colors_a_miss_rate_at_or_below_yellow_green_at_or_below_red_yellow_and_over_red_red
      style = Reporters::ClearText::ZoneStyle.new(yellow: 20, red: 40)

      assert_equal(%i[green yellow red], [style.color(of(1, 5)), style.color(of(2, 5)), style.color(of(3, 5))])
    end

    def test_colors_a_miss_rate_that_does_not_exist_grey
      assert_equal(:grey, Reporters::ClearText::ZoneStyle.new(yellow: 20, red: 40).color(nil))
    end

    def test_colors_a_miss_rate_a_hair_over_a_decimal_yellow_yellow_and_one_a_hair_below_it_green
      style = Reporters::ClearText::ZoneStyle.new(yellow: 33.33, red: 90)

      assert_equal(%i[yellow green], [style.color(of(1, 3)), style.color(of(3332, 10_000))])
    end

    TiedMissRates.each_test(self, "colors_a_miss_rate_at_yellow_green") do |rate, ceiling|
      assert_equal(:green, Reporters::ClearText::ZoneStyle.new(yellow: ceiling, red: 100).color(rate))
    end

    TiedMissRates.each_test(self, "colors_a_miss_rate_at_red_yellow") do |rate, ceiling|
      assert_equal(:yellow, Reporters::ClearText::ZoneStyle.new(yellow: ceiling - 1, red: ceiling).color(rate))
    end
  end
end
