# frozen_string_literal: true

require_relative "wording/two_decimals"

module PokaYokeMutation
  module Orchestrator
    class MissRate < Data.define(:misses, :detected)
      def opportunities
        misses + detected
      end

      def percent
        misses.fdiv(opportunities) * 100
      end

      def over?(ceiling)
        misses * 100 > Rational(ceiling.to_s) * opportunities
      end

      def to_s
        "#{Wording::TwoDecimals.of(percent)}%"
      end

      # @dynamic misses, detected
    end
  end
end
