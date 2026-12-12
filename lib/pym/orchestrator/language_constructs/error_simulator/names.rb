# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        NAMES = %w[
          ArithmeticOperator
          ArrayDeclaration
          AssignmentOperator
          BlockStatement
          BooleanLiteral
          CallExpression
          ConditionalExpression
          EqualityOperator
          LogicalOperator
          MethodExpression
          NullLiteral
          NumberLiteral
          ObjectLiteral
          OptionalChaining
          RangeOperator
          Regex
          StringLiteral
          SymbolLiteral
          UnaryOperator
        ].freeze
        public_constant(:NAMES)
      end
    end
  end
end
