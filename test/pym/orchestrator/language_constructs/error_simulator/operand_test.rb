# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/operand"

module PokaYokeMutation
  class OperandTest < Minitest::Test
    parallelize_me!

    def operand(source)
      Prism.parse(source).value.statements.body.first
    end

    def left_text(source)
      Orchestrator::LanguageConstructs::ErrorSimulator::Operand.left_text(operand(source))
    end

    def test_a_defined_check_with_no_parentheses_goes_in_parentheses_on_the_left
      assert_equal("(defined? b)", left_text("defined? b"))
    end

    def test_a_not_with_no_parentheses_goes_in_parentheses_on_the_left
      assert_equal("(not b)", left_text("not b"))
    end

    def test_an_and_goes_in_parentheses_on_the_left
      assert_equal(["(a and b)", "(a && b)"], ["a and b", "a && b"].map { |source| left_text(source) })
    end

    def test_an_or_goes_in_parentheses_on_the_left
      assert_equal(["(a or b)", "(a || b)"], ["a or b", "a || b"].map { |source| left_text(source) })
    end

    def test_an_assignment_goes_in_parentheses_on_the_left
      sources = ["x = 1", "@x = 1", "@@x = 1", "$x = 1", "X = 1", "B::X = 1", "b.c = 1", "b&.c = 1", "b[0] = 1"]

      assert_equal(sources.map { |source| "(#{source})" }, sources.map { |source| left_text(source) })
    end

    def test_an_assignment_that_changes_its_variable_goes_in_parentheses_on_the_left
      sources = ["x += 1", "x ||= 1", "x &&= 1", "@x ||= 1", "B::X ||= 1", "b.c += 1", "b.c ||= 1", "b[0] += 1"]

      assert_equal(sources.map { |source| "(#{source})" }, sources.map { |source| left_text(source) })
    end

    def test_a_defined_check_with_parentheses_is_its_text_on_the_left
      assert_equal("defined?(b)", left_text("defined?(b)"))
    end

    def test_a_not_with_parentheses_is_its_text_on_the_left
      assert_equal("not(b)", left_text("not(b)"))
    end

    def test_a_bang_is_its_text_on_the_left
      assert_equal("!b", left_text("!b"))
    end

    def test_an_operand_in_parentheses_is_its_text_on_the_left
      sources = ["(a and b)", "(not b)", "(defined? b)"]

      assert_equal(sources, sources.map { |source| left_text(source) })
    end

    def test_other_operands_are_their_text_on_the_left
      sources = ["a", "f(1)", "a + b", "-a", "b.c", "b[0]", "b.c(1)", "b == c"]

      assert_equal(sources, sources.map { |source| left_text(source) })
    end
  end
end
