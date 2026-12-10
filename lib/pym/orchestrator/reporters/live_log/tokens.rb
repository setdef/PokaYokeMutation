# frozen_string_literal: true

require "securerandom"
require_relative "../../../shared_kernel/protocol/live_log_link/token"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        module Tokens
          def self.random
            SharedKernel::Protocol::LiveLogLink::Token.new(SecureRandom.urlsafe_base64(32))
          end
        end
      end
    end
  end
end
