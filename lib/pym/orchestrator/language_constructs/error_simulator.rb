# frozen_string_literal: true

require_relative "error_simulator/constructs/arithmetic_operator"
require_relative "error_simulator/constructs/array_declaration"
require_relative "error_simulator/constructs/assignment_operator"
require_relative "error_simulator/constructs/block_statement"
require_relative "error_simulator/constructs/boolean_literal"
require_relative "error_simulator/constructs/call_expression"
require_relative "error_simulator/constructs/conditional_expression"
require_relative "error_simulator/constructs/equality_operator"
require_relative "error_simulator/constructs/logical_operator"
require_relative "error_simulator/constructs/method_expression"
require_relative "error_simulator/constructs/null_literal"
require_relative "error_simulator/constructs/number_literal"
require_relative "error_simulator/constructs/object_literal"
require_relative "error_simulator/constructs/optional_chaining"
require_relative "error_simulator/constructs/range_operator"
require_relative "error_simulator/constructs/regex"
require_relative "error_simulator/constructs/string_literal"
require_relative "error_simulator/constructs/symbol_literal"
require_relative "error_simulator/constructs/unary_operator"
require_relative "error_simulator/names"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        BY_NAME = [
          Constructs::ArithmeticOperator,
          Constructs::ArrayDeclaration,
          Constructs::AssignmentOperator,
          Constructs::BlockStatement,
          Constructs::BooleanLiteral,
          Constructs::CallExpression,
          Constructs::ConditionalExpression,
          Constructs::EqualityOperator,
          Constructs::LogicalOperator,
          Constructs::MethodExpression,
          Constructs::NullLiteral,
          Constructs::NumberLiteral,
          Constructs::ObjectLiteral,
          Constructs::OptionalChaining,
          Constructs::RangeOperator,
          Constructs::Regex,
          Constructs::StringLiteral,
          Constructs::SymbolLiteral,
          Constructs::UnaryOperator,
        ].to_h { |errors| [errors.name, errors] }
        private_constant(:BY_NAME)
        ALL = BY_NAME.fetch_values(*NAMES).freeze
        FALLBACKS = [Constructs::CallExpression].freeze
        COMPANIONS = [Constructs::SymbolLiteral].freeze
        public_constant(:ALL, :FALLBACKS, :COMPANIONS)
      end
    end
  end
end
