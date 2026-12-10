# frozen_string_literal: true

require "timeout"
require_relative "../../shared_kernel/generic/processes/monotonic_clock"

module PokaYokeMutation
  module Orchestrator
    module Cleanup
      module Limit
        SECONDS = 30

        class Countdown
          MONOTONIC = -> { SharedKernel::Generic::Processes::MonotonicClock.seconds }
          public_constant(:MONOTONIC)

          def initialize(seconds, clock: MONOTONIC)
            @seconds = seconds
            @clock = clock
            @started = nil
          end

          def start
            @started ||= @clock.call
            nil
          end

          def within(&)
            started = @started
            started ? limited(started, &) : yield
          end

          private def limited(started)
            remaining = @seconds - (@clock.call - started)
            return unless remaining.positive?

            Timeout.timeout(remaining) { |_seconds| yield }
          rescue Timeout::Error
            nil
          end
        end

        SYSTEM = Countdown.new(SECONDS)
        public_constant(:SECONDS, :Countdown, :SYSTEM)
      end
    end
  end
end
