# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/symbol_literal"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class SymbolLiteralInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::SymbolLiteral
    end

    def test_a_symbol_and_a_quoted_symbol
      assert_equal(2, assert_errors_site("p(:open, :\"paid in full\")\n", construct_errors, holder: Prism::SymbolNode).size)
    end

    def test_an_interpolated_symbol
      source = "code = 7\np(:\"status_\#{code}\")\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::InterpolatedSymbolNode).size)
    end

    def test_a_hash_key_and_a_key_after_a_colon
      source = "p({ status: 1, :total => 2, \"due\": 3 })\n"
      holders = [Prism::HashNode, Prism::SymbolNode, Prism::HashNode]

      assert_equal(3, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_keyword_name
      source = "def f(at: 1, **rest) = [at, rest]\np f(at: 2)\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::CallNode).size)
    end

    def test_a_key_that_stands_for_its_value
      source = "total = 5\np({ total: })\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_key_and_a_value_of_a_pattern
      source = "h = { total: 5, status: :open }\np(case h\n  in { status: :open, total: } then total\n  end)\n"
      holders = [Prism::HashNode, Prism::HashNode, Prism::SymbolNode, *[Prism::CaseMatchNode] * 3]

      assert_equal(6, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_word_of_a_symbol_array
      assert_equal(2, assert_errors_site("p %i[show edit]\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_a_name_in_alias_and_undef
      source = "class A\n  def a = 1\n  def b = 2\n  def trim\n    alias c a\n    undef b\n  end\nend\n" \
        "A.new.trim\np A.instance_methods(false).sort\n"
      holders = [Prism::AliasMethodNode, Prism::AliasMethodNode, Prism::UndefNode]

      assert_equal(3, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_name_of_each_kind
      source = "code = 7\np [:@total, :@@total, :$total, :Total, :\"@\#{code}\"]\n"
      holders = [*[Prism::SymbolNode] * 4, Prism::InterpolatedSymbolNode]

      assert_equal(5, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_name_as_a_key_and_a_word_of_a_symbol_array
      source = "p({ Total: 1, \"@total\": 2 }, %i[@total $total])\n"
      holders = [Prism::HashNode, Prism::HashNode, Prism::ArrayNode, Prism::ArrayNode]

      assert_equal(4, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_block_argument
      assert_equal(1, assert_errors_site("p [1, 2].map(&:succ)\n", construct_errors, holder: Prism::SymbolNode).size)
    end

    def test_a_symbol_inside_an_interpolation
      assert_equal(1, assert_errors_site("p \"\#{:open}\"\n", construct_errors, holder: Prism::SymbolNode).size)
    end
  end
end
