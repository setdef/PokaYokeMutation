# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Ignored < Data.define(:red_rabbit, :reason)
          # @dynamic red_rabbit, reason
        end
      end
    end
  end
end
