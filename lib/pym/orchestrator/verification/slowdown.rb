# frozen_string_literal: true

require_relative "../plan/time_limit"
require_relative "baseline"
require_relative "baselines"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Slowdown
        def self.scaled(run, factor)
          run.with(timeout_ms: (run.timeout_ms * factor).ceil)
        end

        def initialize(green_rabbit_test, width)
          @green_rabbit_test = green_rabbit_test
          @width = width
        end

        def measured(isolation, runs)
          baselines = runs.first(@width).each_with_index.map { |run, index| baseline(run, index + 1) }
          Baselines.new(baselines).measured(isolation)
        end

        private def baseline(held, number)
          Baseline.new(run: Baseline.on_unchanged_code(held, number, @width), alone_ms: alone_ms(held))
        end

        private def alone_ms(held)
          ids = held.poka_yoke_ids.to_set
          Plan::TimeLimit.total(@green_rabbit_test.results.select { |result| ids.include?(result.poka_yoke.id) })
        end
      end
    end
  end
end
