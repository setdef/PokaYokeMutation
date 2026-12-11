# frozen_string_literal: true

require_relative "miss_rate"

module PokaYokeMutation
  module Orchestrator
    class MinimumMissRate < Data.define(:no_controls, :pending)
      def percent
        lowest.percent
      end

      def to_s
        "at least #{lowest}"
      end

      def over?(ceiling)
        lowest.over?(ceiling)
      end

      private def lowest
        MissRate.new(misses: no_controls, detected: pending)
      end

      # @dynamic no_controls, pending
    end
  end
end
