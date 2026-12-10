# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Events
      class RunAborted < Data.define(:error)
        # @dynamic error
      end
    end
  end
end
