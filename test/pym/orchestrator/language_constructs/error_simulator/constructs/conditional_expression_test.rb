# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/conditional_expression"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class ConditionalExpressionTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::ConditionalExpression
    end

    def test_is_named_for_the_report
      assert_equal("ConditionalExpression", construct_errors.name)
    end

    def test_the_condition_of_an_if_becomes_true_and_false
      assert_equal(["if true then x end", "if false then x end"], changed("if c then x end"))
    end

    def test_the_edit_covers_the_whole_condition
      edit = edits("if a.ready? then x end").first

      assert_equal([3, 11, "true"], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_any_expression_is_a_condition_of_an_if
      assert_equal(%w[true false], replacements("if order then x end"))
    end

    def test_the_condition_of_an_elsif_becomes_true_and_false
      assert_equal(
        [
          "if a then x elsif true then y end",
          "if a then x elsif false then y end",
          "if true then x elsif c then y end",
          "if false then x elsif c then y end",
        ].sort,
        changed("if a then x elsif c then y end").sort
      )
    end

    def test_the_condition_of_an_unless_becomes_true_and_false
      assert_equal(["unless true then x end", "unless false then x end"], changed("unless c then x end"))
    end

    def test_the_condition_of_a_ternary_becomes_true_and_false
      assert_equal(["true ? a : b", "false ? a : b"], changed("c ? a : b"))
    end

    def test_the_condition_of_a_modifier_if_becomes_true_and_false
      assert_equal(["x if true", "x if false"], changed("x if c"))
    end

    def test_the_condition_of_a_modifier_unless_becomes_true_and_false
      assert_equal(["x unless true", "x unless false"], changed("x unless c"))
    end

    def test_the_guard_of_a_case_in_becomes_true_and_false
      assert_equal(
        ["case x; in Integer => n if true then 1; end", "case x; in Integer => n if false then 1; end"],
        changed("case x; in Integer => n if c then 1; end")
      )
    end

    def test_the_guard_of_a_case_in_with_unless_becomes_true_and_false
      assert_equal(
        ["case x; in Integer unless true then 1; end", "case x; in Integer unless false then 1; end"],
        changed("case x; in Integer unless c then 1; end")
      )
    end

    def test_the_condition_of_a_while_loop_becomes_only_false
      assert_equal(["while false do x end"], changed("while c do x end"))
    end

    def test_the_condition_of_a_modifier_while_becomes_only_false
      assert_equal(["x while false"], changed("x while c"))
    end

    def test_the_condition_of_a_begin_end_while_becomes_only_false
      assert_equal(["begin; x; end while false"], changed("begin; x; end while c"))
    end

    def test_the_condition_of_an_until_loop_becomes_only_true
      assert_equal(["until true do x end"], changed("until c do x end"))
    end

    def test_the_condition_of_a_modifier_until_becomes_only_true
      assert_equal(["x until true"], changed("x until c"))
    end

    def test_the_condition_of_a_begin_end_until_becomes_only_true
      assert_equal(["begin; x; end until true"], changed("begin; x; end until c"))
    end

    def test_a_condition_with_multibyte_characters_becomes_true_and_false
      assert_equal(["if true then x end", "if false then x end"], changed("if réponse then x end"))
    end
  end
end
