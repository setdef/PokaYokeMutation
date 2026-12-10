# frozen_string_literal: true

require_relative "../../generic/processes/ending"
require_relative "../json_value"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        class Exited < Data.define(:exit_status, :signal, :timed_out, :duration_ms, :errors)
          include JsonValue

          def self.of(ending)
            new(
              exit_status: ending.exit_status,
              signal: ending.signal,
              timed_out: ending.timed_out,
              duration_ms: ending.duration_ms,
              errors: ending.errors
            )
          end

          def ending
            Generic::Processes::Ending.new(exit_status:, signal:, timed_out:, duration_ms:, errors:)
          end

          # @dynamic exit_status, signal, timed_out, duration_ms, errors
        end
      end
    end
  end
end
