# frozen_string_literal: true

require_relative "stopwatch"
require_relative "tally"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Course
          def initialize(runs, weights, clock)
            @tally = Tally.new(runs.to_h { |run| [run.red_rabbit.id, weights.of(run)] })
            @watch = Stopwatch.new(clock)
          end

          def started(display)
            show(display) if @tally.red_rabbits.positive?
          end

          def completed(result, display)
            show(display) if @tally.record(result)
          end

          def time_passed(display)
            display.tick(@tally, @watch.elapsed) if @tally.red_rabbits.positive?
          end

          private def show(display)
            display.update(@tally, @watch.elapsed)
          end
        end
      end
    end
  end
end
