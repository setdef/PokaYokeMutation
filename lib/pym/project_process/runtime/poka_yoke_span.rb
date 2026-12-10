# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/monotonic_clock"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class PokaYokeSpan
        def initialize(clock = -> { SharedKernel::Generic::Processes::MonotonicClock.milliseconds })
          @clock = clock
          @started = nil
          @finished = nil
        end

        def started
          @started ||= @clock.call
          nil
        end

        def finished
          @finished = @clock.call
          nil
        end

        def duration_ms
          started = @started
          finished = @finished
          (started && finished) ? finished - started : 0.0
        end
      end
    end
  end
end
