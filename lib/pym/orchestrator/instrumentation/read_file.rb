# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class ReadFile < Data.define(:path, :name, :text)
        # @dynamic path, name, text
      end
    end
  end
end
