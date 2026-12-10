# frozen_string_literal: true

require_relative "monotonic_clock"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Timer
          START_SECONDS = 300
          POLL_SECONDS = 0.1
          public_constant(:POLL_SECONDS, :START_SECONDS)

          def self.now
            MonotonicClock.seconds
          end

          def initialize(milliseconds, start_seconds = START_SECONDS, clock: -> { Timer.now })
            @awaiting_poka_yoke = [milliseconds]
            @clock = clock
            @started = clock.call
            @deadline = @started + start_seconds
          end

          def poka_yokes_started
            milliseconds = @awaiting_poka_yoke.shift or return

            # The time limit covers the poka-yokes alone, so the time a process
            # takes to start and load them counts against the fixed limit for
            # starting only.
            @deadline = @clock.call + (milliseconds / 1000.0)
            nil
          end

          def poka_yokes_started?
            @awaiting_poka_yoke.empty?
          end

          def left
            [@deadline - @clock.call, 0.0].max
          end

          def over?
            left.zero?
          end

          def elapsed_ms
            (@clock.call - @started) * 1000
          end
        end
      end
    end
  end
end
