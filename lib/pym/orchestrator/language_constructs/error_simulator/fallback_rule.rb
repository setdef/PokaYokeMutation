# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class FallbackRule < Data.define(:fallbacks, :companions)
          def fallback?(candidate)
            fallbacks.include?(candidate.construct_errors)
          end

          def companion?(candidate)
            companions.include?(candidate.construct_errors)
          end

          # @dynamic fallbacks, companions, to_h
        end
      end
    end
  end
end
