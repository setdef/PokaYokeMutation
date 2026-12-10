# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentPipes < Data.define(:commands, :results)
        # @dynamic commands, results
      end
    end
  end
end
