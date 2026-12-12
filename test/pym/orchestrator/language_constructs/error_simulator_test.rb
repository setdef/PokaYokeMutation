# frozen_string_literal: true

require_relative("../../../support/silent_policy")
require_relative("../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator"
require "pym/orchestrator/language_constructs/error_simulator/walk"

module PokaYokeMutation
  # Checks the list of the errors that are built: that it is in alphabetical order of
  # the names, that it follows the list of names that Configure reads, and that a walk
  # uses it when it is given no other.
  class ErrorSimulatorTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    CATALOG = %w[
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
    private_constant(:CATALOG)

    def test_lists_the_errors_in_alphabetical_order
      assert_equal(CATALOG, ErrorSimulator::ALL.map(&:name))
    end

    def test_names_the_language_constructs_of_the_errors_in_the_order_of_the_list
      assert_equal(ErrorSimulator::NAMES, ErrorSimulator::ALL.map(&:name))
    end

    def test_lists_call_expression_as_the_one_fallback
      assert_equal([ErrorSimulator::Constructs::CallExpression], ErrorSimulator::FALLBACKS)
    end

    def test_lists_symbol_literal_as_the_one_companion
      assert_equal([ErrorSimulator::Constructs::SymbolLiteral], ErrorSimulator::COMPANIONS)
    end

    def test_a_walk_asks_the_errors_of_every_language_construct_in_the_list_when_given_none
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse("total = a + b\n"))

      assert_equal(["a - b"], ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of).red_rabbits.map(&:replacement))
    end

    def test_a_number_with_a_sign_becomes_zero_and_loses_its_sign_in_two_red_rabbits
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse("parts = code.split(':', -1)\n"))
      red_rabbits = ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of).red_rabbits
      numbers = red_rabbits.filter_map do |red_rabbit|
        [red_rabbit.construct_name, red_rabbit.replacement] unless red_rabbit.construct_name == "StringLiteral"
      end

      assert_equal([%w[NumberLiteral 0], %w[UnaryOperator 1]], numbers)
    end
  end
end
