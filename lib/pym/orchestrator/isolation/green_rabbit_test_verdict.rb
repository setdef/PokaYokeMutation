# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "green_rabbit_test_error"
require_relative "green_rabbit_test_reason"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class GreenRabbitTestVerdict < Data.define(:green_rabbit_test, :messages, :ending, :lost_status)
        UNLANDED = "pym never got the result of the green rabbit test."
        private_constant(:UNLANDED)

        def self.awaited(green_rabbit_test, lost_status: nil)
          # @type var found: Array[SharedKernel::Verification::GreenRabbitTestResult]
          found = []
          yield(-> (messages, ending) { found << new(green_rabbit_test:, messages:, ending:, lost_status:).result })
          found.first or raise(SharedKernel::Protocol::RunMessages::Error, UNLANDED)
        end

        def initialize(green_rabbit_test:, messages:, ending:, lost_status: nil)
          super
        end

        def result
          # The poka-yokes are the project's, so what they raised while they loaded stops the
          # verification, as it does when the fork parent reports it.
          unloaded = messages.unloaded
          raise(unloaded.error(ending.errors)) if unloaded

          found = messages.found
          unless found && passed?
            raise(
              GreenRabbitTestError,
              GreenRabbitTestReason.new(green_rabbit_test:, messages:, ending:, lost_status:).to_s
            )
          end

          found
        end

        private def passed?
          !messages.failure && messages.ended? && ending.clean?
        end

        # @dynamic green_rabbit_test, messages, ending, lost_status
      end
    end
  end
end
