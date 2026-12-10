# frozen_string_literal: true

require_relative "change"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module Lookaround
            OPENING = /\A\(\?<?[=!]/
            private_constant(:OPENING)

            def self.of(expression)
              return [] unless expression.type == :assertion

              [Change.of(expression, "Lookaround", negated(expression.to_s(:base)))]
            end

            def self.negated(text)
              text.sub(OPENING) { |opening| opening.tr("=!", "!=") }
            end
            private_class_method(:negated)
          end
        end
      end
    end
  end
end
