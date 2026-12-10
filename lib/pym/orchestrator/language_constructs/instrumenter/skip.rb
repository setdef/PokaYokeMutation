# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Skip < Data.define(:red_rabbit, :reason)
          # @dynamic red_rabbit, reason
        end
      end
    end
  end
end
