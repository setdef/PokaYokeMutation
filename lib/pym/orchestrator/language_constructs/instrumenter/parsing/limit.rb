# frozen_string_literal: true

require_relative "../../../../shared_kernel/generic/processes/monotonic_clock"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          module Limit
            FACTOR = 100
            FLOOR = 30.0
            public_constant(:FACTOR, :FLOOR)

            def self.seconds(source, syntax)
              started = SharedKernel::Generic::Processes::MonotonicClock.seconds
              syntax.parse(source)
              elapsed = SharedKernel::Generic::Processes::MonotonicClock.since(started)
              # With Ruby 4.0.10 and Prism 2.1.0, a worker for each processor, on
              # idle and loaded computers on Linux and Windows, the longest wait
              # for a verdict after a worker's first was 217 times one parse in
              # this process for a 1.6 KB file, 100 times for 30 KB, and 13 times
              # or less from 150 KB, where the gap is mostly the switch to the
              # worker and back, 13 to 80 ms. The longest such wait took 1.1
              # seconds, and a worker's start up to 1.2 seconds, so FLOOR covers
              # the small files many times over, and FACTOR the large ones.
              [FLOOR, elapsed * FACTOR].max
            end
          end
        end
      end
    end
  end
end
