# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/monotonic_clock"

module PokaYokeMutation
  module Orchestrator
    module ProcessControl
      class ReadDeadline
        def initialize(seconds)
          @seconds = seconds
          @at = SharedKernel::Generic::Processes::MonotonicClock.seconds + seconds
        end

        def renewed
          ReadDeadline.new(@seconds)
        end

        def left
          [@at - SharedKernel::Generic::Processes::MonotonicClock.seconds, 0.0].max
        end
      end
    end
  end
end
