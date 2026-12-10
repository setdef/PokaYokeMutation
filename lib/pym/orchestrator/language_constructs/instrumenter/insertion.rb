# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Insertion < Data.define(:offset, :order, :text)
          # @dynamic offset, order, text
        end
      end
    end
  end
end
