# frozen_string_literal: true

require_relative "../red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    module Events
      class RedRabbitTestCompleted < Data.define(:result)
        # @dynamic result
      end
    end
  end
end
