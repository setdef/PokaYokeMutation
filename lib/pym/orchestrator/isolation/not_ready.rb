# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../../shared_kernel/protocol/run_messages/message"
require_relative "../../shared_kernel/protocol/run_messages/unloaded"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class NotReady < Data.define(:said, :errors)
        ENDED = "The fork parent ended before it loaded the poka-yokes, and said %<said>s.\n%<errors>s"
        READY = { ready: true }.transform_keys(&:to_s).freeze
        SLOW = "The fork parent didn't load the poka-yokes within %<seconds>p seconds. %<advice>s"
        private_constant(:ENDED, :READY, :SLOW)

        def self.late(seconds, advice)
          SharedKernel::Protocol::RunMessages::Error.new(format(SLOW, seconds:, advice:))
        end

        def error
          return if said == READY

          heard = SharedKernel::Protocol::RunMessages::Message.read(said)
          return heard.error(errors) if heard.is_a?(SharedKernel::Protocol::RunMessages::Unloaded)

          SharedKernel::Protocol::RunMessages::Error.new(format(ENDED, said: said&.inspect || "nothing", errors:))
        end

        # @dynamic said, errors
      end
    end
  end
end
