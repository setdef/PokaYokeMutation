# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module NameKind
          WORD = "pym_was_here"
          private_constant(:WORD)

          def self.replacement(node)
            # A mistake in a name keeps its kind: Ruby raises nothing for
            # instance_variable_defined?(:@totl) or const_defined?(:Strng), and raises NameError
            # for a name of another kind.
            case leading_text(node)
            when /\A@@/ then "@@#{WORD}"
            when /\A@/ then "@#{WORD}"
            when /\A\$/ then "$#{WORD}"
            when /\A[\p{Lu}\p{Lt}]/ then "PymWasHere"
            else WORD
            end
          end

          def self.leading_text(node)
            return node.unescaped if node.is_a?(Prism::SymbolNode)

            first = node.parts.first
            first.is_a?(Prism::StringNode) ? first.unescaped : ""
          end
          private_class_method(:leading_text)
        end
      end
    end
  end
end
