# frozen_string_literal: true

require_relative "change"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Quantifier
            def self.of(expression)
              quantifier = expression.quantifier
              return [] unless quantifier

              [Change.new(kind: "Quantifier", offset: quantifier.ts, original: quantifier.text, replacement: "")]
            end
          end
        end
      end
    end
  end
end
