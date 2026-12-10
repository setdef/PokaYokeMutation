# frozen_string_literal: true

require_relative "../red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    module Events
      class RunCompleted < Data.define(:results)
        # @dynamic results
      end
    end
  end
end
