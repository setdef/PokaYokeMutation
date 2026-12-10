# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/block_statement"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class BlockStatementTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::BlockStatement
    end

    def test_is_named_for_the_report
      assert_equal("BlockStatement", construct_errors.name)
    end

    def test_the_body_of_a_method_becomes_nil
      source = "def apply(order)\n  total = order.total\n  total.round(2)\nend\n"

      assert_equal(["def apply(order)\n  nil\nend\n"], changed(source))
    end

    def test_the_edit_covers_the_statements_of_the_body
      edit = edits("def f\n  a\n  b\nend\n").first

      assert_equal([8, 13, "nil"], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_the_body_of_an_endless_method_becomes_nil
      assert_equal(["def f(x) = nil"], changed("def f(x) = x + 1"))
    end

    def test_the_body_of_a_block_with_braces_becomes_nil
      assert_equal(["items.map { |item| nil }"], changed("items.map { |item| item.price }"))
    end

    def test_the_body_of_a_block_with_do_becomes_nil
      assert_equal(["items.each do |item| nil end"], changed("items.each do |item| item.save end"))
    end

    def test_the_body_of_a_lambda_becomes_nil
      assert_equal(["-> { nil }"], changed("-> { x }"))
    end

    def test_the_body_of_a_lambda_with_parameters_becomes_nil
      assert_equal(["->(x) { nil }"], changed("->(x) { x * 2 }"))
    end

    def test_each_branch_of_an_if_becomes_nil_in_the_order_of_the_tree
      assert_equal(
        [
          "if a then nil elsif c then d else e end",
          "if a then b elsif c then nil else e end",
          "if a then b elsif c then d else nil end",
        ],
        changed("if a then b elsif c then d else e end")
      )
    end

    def test_the_body_of_an_unless_and_its_else_become_nil
      assert_equal(
        ["unless a then nil else c end", "unless a then b else nil end"],
        changed("unless a then b else c end")
      )
    end

    def test_the_statement_of_a_modifier_if_becomes_nil
      assert_equal(["nil if ready"], changed("save if ready"))
    end

    def test_the_statement_of_a_modifier_unless_becomes_nil
      assert_equal(["nil unless ready"], changed("save unless ready"))
    end

    def test_each_branch_of_a_ternary_becomes_nil
      assert_equal(["ready ? nil : b", "ready ? a : nil"], changed("ready ? a : b"))
    end

    def test_the_body_of_an_until_loop_becomes_nil
      assert_equal(["until a do nil end"], changed("until a do b end"))
    end

    def test_a_body_inside_a_body_makes_a_red_rabbit_for_each_in_the_order_of_the_tree
      assert_equal(2, edits("def f\n  items.map { |item| item.price }\nend\n").size)
    end

    def test_the_statements_of_a_multibyte_body_become_nil
      assert_equal(["def f = nil"], changed("def f = 'réponse'"))
    end
  end
end
