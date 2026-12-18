# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class Ending < Data.define(:exit_status, :signal, :timed_out, :duration_ms, :errors)
          def self.of(status, timed_out:, duration_ms:)
            number = status.termsig
            new(
              exit_status: status.exitstatus,
              signal: number && Signal.signame(number),
              timed_out:,
              duration_ms:,
              errors: ""
            )
          end

          def self.ended_test(duration_ms:)
            new(exit_status: 0, signal: nil, timed_out: false, duration_ms:, errors: "")
          end

          def clean?
            exit_status.eql?(0)
          end

          def lost?
            !(exit_status || signal || timed_out)
          end

          def description
            return "was ended by signal #{signal}" if signal

            exit_status ? "exited with status #{exit_status}" : "ended, and Ruby lost its status"
          end

          # @dynamic exit_status, signal, timed_out, duration_ms, errors
        end
      end
    end
  end
end
