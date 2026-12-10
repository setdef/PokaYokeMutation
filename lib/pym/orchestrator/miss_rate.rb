# frozen_string_literal: true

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

      # @dynamic misses, detected
    end
  end
end
