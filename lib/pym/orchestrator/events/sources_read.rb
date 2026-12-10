# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Events
      class SourcesRead < Data.define(:texts)
        # @dynamic texts
      end
    end
  end
end
