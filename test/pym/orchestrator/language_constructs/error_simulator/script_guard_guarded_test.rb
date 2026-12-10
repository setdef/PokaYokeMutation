# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/script_guard"

module PokaYokeMutation
  class ScriptGuardGuardedTest < Minitest::Test
    parallelize_me!

    def guarded(source)
      node = Prism.parse(source).value.statements.body.first
      Orchestrator::LanguageConstructs::ErrorSimulator::ScriptGuard.guarded(node).map(&:slice)
    end

    def test_the_condition_of_an_if_that_holds_the_check_is_guarded
      assert_equal(["foo(__FILE__ == $0)"], guarded("main if foo(__FILE__ == $0)"))
    end

    def test_the_condition_of_an_unless_a_while_an_until_and_a_ternary_that_holds_the_check_is_guarded
      sources = [
        "a unless [$0 == __FILE__]",
        "a while b { __FILE__ != $0 }",
        "a until (__FILE__ == $0)",
        "c(__FILE__ == $0) ? 2 : 3",
      ]
      expected = [["[$0 == __FILE__]"], ["b { __FILE__ != $0 }"], ["(__FILE__ == $0)"], ["c(__FILE__ == $0)"]]

      assert_equal(expected, sources.map { |source| guarded(source) })
    end

    def test_an_operand_of_a_logical_operator_that_holds_the_check_is_guarded
      assert_equal(["foo(__FILE__ == $0)"], guarded("foo(__FILE__ == $0) && b"))
    end

    def test_each_operand_of_a_logical_operator_that_holds_the_check_is_guarded
      assert_equal(["a(__FILE__ == $0)", "b { $0 == __FILE__ }"], guarded("a(__FILE__ == $0) or b { $0 == __FILE__ }"))
    end

    def test_the_operand_of_a_negation_that_holds_the_check_is_guarded
      assert_equal(["a(__FILE__ == $0)"], guarded("!a(__FILE__ == $0)"))
    end

    def test_nothing_is_guarded_in_a_node_whose_conditions_and_operands_hold_no_check
      sources = ["if a(__FILE__ == name)\n  b\nend\n", "a && b", "!a", "a.b(__FILE__ == $0)"]

      assert_equal([[], [], [], []], sources.map { |source| guarded(source) })
    end

    def test_the_body_of_a_node_is_not_guarded_by_the_check_in_it
      assert_empty(guarded("if a\n  b(__FILE__ == $0)\nend\n"))
    end
  end
end
