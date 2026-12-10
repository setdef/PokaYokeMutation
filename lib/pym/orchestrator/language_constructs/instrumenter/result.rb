# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Result < Data.define(:source, :skipped)
          # @dynamic source, skipped
        end
      end
    end
  end
end
