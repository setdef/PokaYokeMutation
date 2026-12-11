# frozen_string_literal: true

require_relative "../pending"

module PokaYokeMutation
  module Orchestrator
    module Events
      class RunEndedAtPlan < Data.define(:results)
        # @dynamic results
      end
    end
  end
end
