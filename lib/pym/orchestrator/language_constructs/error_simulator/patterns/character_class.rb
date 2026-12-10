# frozen_string_literal: true

require "regexp_parser"
require_relative "change"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Patterns
          module CharacterClass
            def self.of(expression)
              return [] unless expression.is_a?(Regexp::Expression::CharacterSet)

              [Change.of(expression, "Character class", negated(expression))]
            end

            def self.negated(expression)
              text = expression.to_s(:base)
              expression.negative? ? text.sub("[^", "[") : text.sub("[", "[^")
            end
            private_class_method(:negated)
          end
        end
      end
    end
  end
end
