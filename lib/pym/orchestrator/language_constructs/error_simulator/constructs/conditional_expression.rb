# frozen_string_literal: true

require "prism"
require_relative "../alternatives"
require_relative "../condition_values"
require_relative "../edit"
require_relative "../operand_values"
require_relative "../operator_call"
require_relative "../place"
require_relative "../script_guard"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module ConditionalExpression
            COMPARISONS = %i[== != < <= > >=].freeze
            private_constant(:COMPARISONS)

            OPERATORS = [Prism::AndNode, Prism::OrNode, Prism::MatchPredicateNode].freeze
            private_constant(:OPERATORS)

            ANYWHERE = %w[true false].freeze
            private_constant(:ANYWHERE)

            def self.name
              "ConditionalExpression"
            end

            def self.edits(node, ancestors)
              values = replacements(node, ancestors).map { |text| Edit.over(node.location, text) }
              values + Alternatives.dropping(node, ancestors)
            end

            def self.replacements(node, ancestors)
              return [] if skipped?(node)

              place = Place.of(node, ancestors)
              ConditionValues.of(place) || (operator?(node) ? OperandValues.of(place) || elsewhere(node) : [])
            end
            private_class_method(:replacements)

            def self.elsewhere(node)
              # A condition or an operand that holds the script guard never gets these errors, so
              # only an operator that stands elsewhere gets them.
              ScriptGuard.holds?(node) ? [] : ANYWHERE
            end
            private_class_method(:elsewhere)

            def self.skipped?(node)
              literal?(node) || parenthesized?(node)
            end
            private_class_method(:skipped?)

            def self.literal?(node)
              # BooleanLiteral already turns true into false and false into true, and the other edit
              # here would give back the original.
              node.is_a?(Prism::TrueNode) || node.is_a?(Prism::FalseNode)
            end
            private_class_method(:literal?)

            def self.parenthesized?(node)
              # The statement inside stands where the parentheses stand, and gets the
              # edits, so edits of the whole would repeat them.
              statements = node.is_a?(Prism::ParenthesesNode) && node.body
              statements.is_a?(Prism::StatementsNode) && statements.body.one?
            end
            private_class_method(:parenthesized?)

            def self.operator?(node)
              OPERATORS.include?(node.class) || OperatorCall.of(node, COMPARISONS).is_a?(Prism::CallNode)
            end
            private_class_method(:operator?)
          end
        end
      end
    end
  end
end
