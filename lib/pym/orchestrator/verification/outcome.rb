# frozen_string_literal: true

require_relative "../metrics"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Outcome
        def self.completed(results)
          new(metrics(results).miss_rate) { |listener| listener.completed(results) }
        end

        def self.ended_at_plan(results)
          new(metrics(results).minimum_miss_rate) { |listener| listener.ended_at_plan(results) }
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

        def self.metrics(results)
          Metrics.count(results.map(&:status))
        end
        private_class_method(:metrics)
      end
    end
  end
end
