# frozen_string_literal: true

require_relative "../metrics"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Outcome
        def self.completed(results)
          new(Metrics.count(results.map(&:status)).miss_rate) { |listener| listener.completed(results) }
        end

        def self.without_poka_yoke
          new(nil, &:without_poka_yoke)
        end

        def initialize(miss_rate, &telling)
          @miss_rate = miss_rate
          @telling = telling
        end

        def tell(listener)
          @telling.call(listener)
          @miss_rate
        end
      end
    end
  end
end
