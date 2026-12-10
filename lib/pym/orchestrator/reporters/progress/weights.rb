# frozen_string_literal: true

require_relative "../../plan/time_limit"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Weights
          def self.none
            new({}, 0.0)
          end

          def self.of(green_rabbit_test)
            new(green_rabbit_test.results.to_h { |result| [result.poka_yoke.id, result.duration_ms] }, Plan::TimeLimit.overhead(green_rabbit_test))
          end

          def initialize(durations, overhead)
            @durations = durations
            @overhead = overhead
          end

          def of(run)
            net = run.poka_yoke_ids.sum(0.0) { |id| @durations.fetch(id, 0.0) }
            run.static ? net + @overhead : net
          end
        end
      end
    end
  end
end
