# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/conditional_expression"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class ConditionalExpressionPatternsTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::ConditionalExpression
    end

    def test_a_pattern_match_becomes_true_and_false
      assert_equal(%w[true false], changed("x in Integer"))
    end

    def test_a_pattern_match_in_parentheses_becomes_true_and_false
      assert_equal(["ok = (true)", "ok = (false)"], changed("ok = (x in Integer)"))
    end

    def test_a_pattern_match_with_a_hash_pattern_becomes_true_and_false
      assert_equal(["f((true))", "f((false))"], changed("f((x in { id: }))"))
    end

    def test_a_pattern_match_that_is_a_condition_gets_one_pair_and_not_two
      assert_equal(["if true then y end", "if false then y end"], changed("if x in Integer then y end"))
    end

    def test_a_pattern_match_operand_of_and_becomes_only_true
      assert_equal(["ok = (true)", "ok = (false)", "ok = (a && (true))"], changed("ok = (a && (x in Integer))"))
    end

    def test_a_pattern_match_operand_of_or_becomes_only_false
      assert_equal(["ok = (true)", "ok = (false)", "ok = (a || (false))"], changed("ok = (a || (x in Integer))"))
    end

    def test_a_required_pattern_match_gets_no_red_rabbit
      assert_empty(edits("x => Integer\n"))
    end

    def test_a_required_pattern_match_keeps_its_value_and_loses_each_alternative
      assert_equal(["x => B\n", "x => A\n"], changed("x => A | B\n"))
    end

    def test_a_case_in_gets_no_red_rabbit_for_its_clauses
      assert_empty(edits("case x\nin [Integer, y] then 1\nend\n"))
    end

    def test_each_alternative_of_two_is_dropped
      assert_equal(["x in B", "x in A"], changed("x in A | B").drop(2))
    end

    def test_each_alternative_of_three_is_dropped_once
      assert_equal(["x in B | C", "x in A | C", "x in A | B"], changed("x in A | B | C").drop(2))
    end

    def test_the_alternatives_that_stay_keep_their_spacing
      assert_equal(["x in 2 |3", "x in 1 |3", "x in 1|2"], changed("x in 1|2 |3").drop(2))
    end

    def test_the_edit_of_an_alternative_covers_the_whole_alternation
      edit = edits("ok = (x in 1 | 2)\n").last

      assert_equal([11, 16, "1"], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_alternatives_in_a_case_in_clause_are_dropped
      assert_equal(["case x\nin 2 then 1\nend", "case x\nin 1 then 1\nend"], changed("case x\nin 1 | 2 then 1\nend"))
    end

    def test_alternatives_in_an_array_pattern_are_dropped
      assert_equal(["x in [2, y]", "x in [1, y]"], changed("x in [1 | 2, y]").drop(2))
    end

    def test_alternatives_with_a_binding_outside_them_are_dropped
      assert_equal(["x in Float => n", "x in Integer => n"], changed("x in Integer | Float => n").drop(2))
    end

    def test_a_parenthesized_alternation_inside_another_drops_its_own_alternatives
      assert_equal(["x in 3", "x in (1 | 2)", "x in (2) | 3", "x in (1) | 3"], changed("x in (1 | 2) | 3").drop(2))
    end
  end
end
