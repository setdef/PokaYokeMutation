# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/boolean_literal"
require "pym/orchestrator/language_constructs/error_simulator/constructs/logical_operator"
require_relative("../../../../support/construct_errors_case")

module PokaYokeMutation
  # A red rabbit of an operator that has the script guard, `__FILE__ == $0`, as an
  # operand would run the file's script code inside the poka-yokes' process.
  class ScriptGuardSitesTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def replacements_of(construct_errors, source)
      edits = nodes_of(Prism.parse(source).value).flat_map { |node, ancestors| construct_errors.edits(node, ancestors) }
      edits.map(&:replacement)
    end

    def logical(source)
      replacements_of(Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::LogicalOperator, source)
    end

    def boolean(source)
      replacements_of(Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::BooleanLiteral, source)
    end

    def test_logical_operator_makes_no_red_rabbit_of_an_operator_that_has_the_check_as_an_operand
      sources = [
        "__FILE__ == $0 and main",
        "main and __FILE__ == $0",
        "$0 == __FILE__ or main",
        "main || $0 == __FILE__",
      ]

      assert_empty(sources.flat_map { |source| logical(source) })
    end

    def test_logical_operator_makes_no_red_rabbit_of_an_operator_that_has_the_check_in_parentheses_as_an_operand
      assert_empty(["(__FILE__ == $0) && main", "main || ((__FILE__ == $0))"].flat_map { |source| logical(source) })
    end

    def test_logical_operator_makes_no_red_rabbit_of_an_operator_that_has_the_check_deeper_inside_it
      sources = ["a && (b || (c && __FILE__ == $0))", "main if x || (a && $0 != __FILE__)"]

      assert_empty(sources.flat_map { |source| logical(source) })
    end

    def test_logical_operator_makes_no_red_rabbit_of_an_operator_that_has_the_check_in_a_call_an_array_or_a_block
      sources = ["foo(__FILE__ == $0) && main", "main || [$0 == __FILE__].any?", "items.any? { __FILE__ != $0 } and a"]

      assert_empty(sources.flat_map { |source| logical(source) })
    end

    def test_logical_operator_makes_a_red_rabbit_of_an_operator_that_has_the_check_only_in_its_body
      assert_equal(["a || b"], logical("if c\n  a && b\n  __FILE__ == $0\nend\n"))
    end

    def test_logical_operator_makes_a_red_rabbit_of_an_operator_that_has_another_comparison_as_an_operand
      red_rabbits = logical("__FILE__ == name && main") + logical("$0 == $PROGRAM_NAME and main")

      assert_equal(["__FILE__ == name || main", "$0 == $PROGRAM_NAME or main"], red_rabbits)
    end

    def test_boolean_literal_makes_no_red_rabbit_of_an_unless_or_an_until_whose_condition_is_the_check
      sources = ["unless __FILE__ == $0\n  a\nend\n", "until $0 == __FILE__\n  a\nend\n"]
      modifiers = ["a unless __FILE__ == $0", "a until $0 == __FILE__"]

      assert_empty((sources + modifiers).flat_map { |source| boolean(source) })
    end

    def test_boolean_literal_makes_no_red_rabbit_of_an_unless_whose_condition_is_the_check_in_parentheses
      assert_empty(boolean("unless (__FILE__ == $0)\n  a\nend\n"))
    end

    def test_boolean_literal_makes_no_red_rabbit_of_a_negation_whose_operand_is_the_check
      sources = ["!(__FILE__ == $0)", "not(__FILE__ == $0)", "!($PROGRAM_NAME == __FILE__)"]

      assert_empty(sources.flat_map { |source| boolean(source) })
    end

    def test_boolean_literal_makes_no_red_rabbit_of_an_unless_or_a_negation_with_the_check_deeper_inside_its_condition
      sources = [
        "unless a && (b || __FILE__ == $0)\n  a\nend\n",
        "!(a && __FILE__ != $0)",
        "a until b || $0 == __FILE__",
      ]

      assert_empty(sources.flat_map { |source| boolean(source) })
    end

    def test_boolean_literal_makes_no_red_rabbit_of_a_node_that_has_the_check_in_a_call_an_array_or_a_block
      sources = [
        "unless foo(__FILE__ == $0)\n  a\nend\n",
        "!foo(__FILE__ == $0)",
        "a until [$0 == __FILE__, b].any?",
        "not items.any? { __FILE__ != $0 }",
      ]

      assert_empty(sources.flat_map { |source| boolean(source) })
    end

    def test_boolean_literal_makes_a_red_rabbit_of_an_unless_or_a_negation_whose_condition_is_another_comparison
      sources = ["unless __FILE__ == name\n  a\nend\n", "!(a == b)", "unless a == $0\n  a\nend\n"]

      assert_equal([["if"], ["(a == b)"], ["if"]], sources.map { |source| boolean(source) })
    end

    def test_boolean_literal_makes_a_red_rabbit_of_a_literal_inside_a_node_that_the_check_decides
      assert_equal(%w[false true], boolean("unless __FILE__ == $0\n  a(true)\nelse\n  b(false)\nend\n"))
    end
  end
end
