# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/miss_rate"

module PokaYokeMutation
  # Miss rates that equal a whole-number ceiling exactly. The first ones land
  # over it when they are computed in floating point: `misses.fdiv(total) * 100`
  # is 28.000000000000004 for 7 of 25. The rest are the mutation scores that
  # fell below their level in floating point, as miss rates.
  module ::TiedMissRates
    # Each tie is `[misses, total, ceiling]`.
    ALL = [
      [11, 20, 55],
      [7, 25, 28],
      [14, 25, 56],
      [7, 50, 14],
      [7, 100, 7],
      [55, 100, 55],
      [56, 100, 56],
      [110, 200, 55],
      [21, 50, 42],
      [71, 100, 71],
      [43, 100, 43],
      [42, 100, 42],
      [63, 150, 42],
      [142, 200, 71],
      [86, 200, 43],
      [84, 200, 42],
    ].freeze
    public_constant(:ALL)

    # Defines a test named `name`, for each tie, that yields the tie's miss rate and ceiling.
    def self.each_test(test_class, name, &check)
      ALL.each do |misses, total, ceiling|
        test_class.define_method(:"test_#{name}_with_#{misses}_of_#{total}_and_a_ceiling_of_#{ceiling}") do
          instance_exec(Orchestrator::MissRate.new(misses:, detected: total - misses), ceiling, &check)
        end
      end
    end
  end
end
