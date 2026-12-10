# frozen_string_literal: true

require_relative "../../shared_kernel/verification/green_rabbit_test_result"

module PokaYokeMutation
  module Orchestrator
    module Events
      class GreenRabbitTestCompleted < Data.define(:result)
        # @dynamic result
      end
    end
  end
end
