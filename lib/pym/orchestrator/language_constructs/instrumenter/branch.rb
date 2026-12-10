# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Branch < Data.define(:id, :text)
          # @dynamic id, text
        end
      end
    end
  end
end
