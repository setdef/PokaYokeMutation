# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/symbol_literal"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  # The kind of name that a symbol holds, which SymbolLiteral's red rabbits keep.
  class SymbolLiteralNamesTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::SymbolLiteral
    end

    def test_a_name_keeps_its_kind
      sources = [":@total", ":@@total", ":$total", ":Total", ":\"@total\"", "%s(@total)", ":$1", ":Ñame"]
      expected = [":@pym_was_here", ":@@pym_was_here", ":$pym_was_here", ":PymWasHere"] +
        [":@pym_was_here", ":@pym_was_here", ":$pym_was_here", ":PymWasHere"]

      assert_equal(expected, sources.flat_map { |source| replacements(source) })
    end

    def test_a_name_of_a_kind_that_is_not_one_of_the_four_becomes_pym_was_here
      sources = [":total", ":total?", ":_Total", ":+", ":a@b", ":a$b"]

      assert_equal([":pym_was_here"] * 6, sources.flat_map { |source| replacements(source) })
    end

    def test_an_interpolated_name_keeps_the_kind_that_its_first_text_gives
      sources = [":\"@\#{attribute}\"", ":\"@@\#{attribute}\"", ":\"$\#{attribute}\"", ":\"Total\#{code}\""]
      expected = [":@pym_was_here", ":@@pym_was_here", ":$pym_was_here", ":PymWasHere"]

      assert_equal(expected, sources.flat_map { |source| replacements(source) })
    end

    def test_an_interpolated_name_that_starts_with_code_becomes_pym_was_here
      assert_equal([":pym_was_here"], replacements(":\"\#{prefix}@total\""))
    end

    def test_a_word_of_a_symbol_array_keeps_its_kind
      assert_equal(["%i[@pym_was_here $total]", "%i[@total $pym_was_here]"], changed("%i[@total $total]"))
    end

    def test_a_constant_name_as_a_key_becomes_a_constant_name
      assert_equal(["{ PymWasHere: 1 }", "{ PymWasHere: Total }"], changed("{ Total: 1 }") + changed("{ Total: }"))
    end

    def test_a_key_that_is_a_quoted_name_keeps_its_kind_in_quotes
      sources = ['{ "@total": 1 }', '{ "$total": 1 }']

      assert_equal(['"@pym_was_here":', '"$pym_was_here":'], sources.flat_map { |source| replacements(source) })
    end
  end
end
