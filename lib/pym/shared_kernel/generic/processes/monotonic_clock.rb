# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module MonotonicClock
          def self.seconds
            Process.clock_gettime(Process::CLOCK_MONOTONIC)
          end

          def self.since(reading)
            seconds - reading
          end

          def self.milliseconds
            Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond)
          end
        end
      end
    end
  end
end
