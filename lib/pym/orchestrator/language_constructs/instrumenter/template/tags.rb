# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Template
          class Tags < Data.define(:code, :comments)
            # @dynamic code, comments
          end
        end
      end
    end
  end
end
