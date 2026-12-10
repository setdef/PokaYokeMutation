# frozen_string_literal: true

require_relative "duration_text"
require_relative "status_counts"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Tally
          def initialize(weights)
            @weights = weights.values.sum.zero? ? weights.transform_values { 1.0 } : weights
            @total = @weights.values.sum(0.0)
            @done = 0.0
            @counts = StatusCounts.new
          end

          def red_rabbits
            @weights.size
          end

          def completed
            @counts.completed
          end

          def falsely_accepted
            @counts.falsely_accepted
          end

          def timed_out
            @counts.timed_out
          end

          def record(result)
            weight = @weights[result.red_rabbit.id] or return
            @done += weight
            @counts.add(result.status)
            weight
          end

          def fraction
            (completed == red_rabbits) ? 1.0 : @done / @total
          end

          def percent
            (fraction * 100).floor
          end

          def times(elapsed)
            left = seconds_left(elapsed)
            "elapsed: #{DurationText.of(elapsed.floor)}, remaining: #{left ? DurationText.of(left) : 'n/a'}"
          end

          def seconds_left(elapsed)
            return unless @done.positive?

            left = ((elapsed.floor / @done) * (@total - @done)).floor
            left if left.positive?
          end
        end
      end
    end
  end
end
