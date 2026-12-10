# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/json_value"
require_relative "../red_rabbit_result"
require_relative "result_shape"
require_relative "stored_time"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class StoredResult < Data.define(:stored_at, :result)
        include SharedKernel::Protocol::JsonValue

        REUSED = "Reused from the verification of %<when>s."
        ONE = "the verification of %<when>s"
        SEVERAL = "the verifications of %<first>s to %<last>s"
        private_constant(:REUSED, :ONE, :SEVERAL)

        def self.origin(stored, otherwise)
          first, last = stored.map(&:shown_at).minmax
          (first == last) ? format(ONE, when: first || otherwise) : format(SEVERAL, first:, last:)
        end

        def self.readers
          {
            stored_at: StoredTime.method(:read).to_proc,
            result: -> (value) { ResultShape.check(RedRabbitResult.from_h(value)) },
          }
        end

        def of?(files)
          files.include?(result.red_rabbit.file.b)
        end

        def marked
          result.with(status_reason: [format(REUSED, when: shown_at), result.status_reason].compact.join("\n"))
        end

        def shown_at
          StoredTime.shown(stored_at)
        end

        # @dynamic stored_at, result
      end
    end
  end
end
