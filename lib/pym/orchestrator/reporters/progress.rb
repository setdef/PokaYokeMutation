# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/monotonic_clock"
require_relative "../events"
require_relative "ink"
require_relative "progress/animated"
require_relative "progress/logged"
require_relative "progress/stopwatch"
require_relative "progress/tally"
require_relative "progress/weights"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        MONOTONIC = -> { SharedKernel::Generic::Processes::MonotonicClock.seconds }
        public_constant(:MONOTONIC)

        def self.animated(io:, columns:, color:)
          new(display: Animated.new(io, columns, Ink.new(enabled: color)), clock: MONOTONIC)
        end

        def self.logged(io:, color:)
          new(display: Logged.new(io, Ink.new(enabled: color)), clock: MONOTONIC)
        end

        def initialize(display:, clock:)
          @display = display
          @weights = Weights.none
          @tally = Tally.new({})
          @watch = Stopwatch.new(clock)
        end

        def call(event)
          case event
          when Events::GreenRabbitTestCompleted then timed(event)
          when Events::PlanReady then planned(event)
          when Events::RedRabbitTestCompleted then red_rabbit_test_completed(event)
          when Events::RunCompleted, Events::RunAborted then @display.finish
          end
        end

        private def timed(event)
          @weights = Weights.of(event.result)
        end

        private def red_rabbit_test_completed(event)
          show if @tally.record(event.result)
        end

        private def planned(event)
          runs = event.running
          @watch.restart
          @tally = Tally.new(runs.to_h { |run| [run.red_rabbit.id, @weights.of(run)] })
          show unless runs.empty?
        end

        private def show
          @display.update(@tally, @watch.elapsed)
        end
      end
    end
  end
end
