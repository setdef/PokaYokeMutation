# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/monotonic_clock"
require_relative "../events"
require_relative "ink"
require_relative "progress/animated"
require_relative "progress/course"
require_relative "progress/logged"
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
          @clock = clock
          @weights = Weights.none
          @course = Course.new([], @weights, clock)
        end

        def call(event)
          case event
          when Events::GreenRabbitTestCompleted then timed(event)
          when Events::PlanReady then planned(event)
          when Events::RedRabbitTestCompleted then red_rabbit_test_completed(event)
          when Events::PulseBeat then time_passed
          when Events::RunCompleted, Events::RunAborted then @display.finish
          end
        end

        private def timed(event)
          @weights = Weights.of(event.result)
        end

        private def red_rabbit_test_completed(event)
          @course.completed(event.result, @display)
        end

        private def time_passed
          @course.time_passed(@display)
        end

        private def planned(event)
          @course = Course.new(event.running, @weights, @clock)
          @course.started(@display)
        end
      end
    end
  end
end
