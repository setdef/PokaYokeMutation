# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/array_declaration"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class ArrayDeclarationInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::ArrayDeclaration
    end

    def test_an_array_literal
      assert_equal(1, assert_errors_site("p([1, 2])\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_an_empty_array
      assert_equal(1, assert_errors_site("p([])\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_a_word_array
      assert_equal(1, assert_errors_site("p(%w[a b])\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_a_symbol_array
      assert_equal(1, assert_errors_site("p(%i[a b])\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_an_array_with_a_splat
      source = "items = [1, 2]\np([*items, 3])\n"

      assert_equal(2, assert_errors_site(source, construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_an_array_that_is_a_receiver
      assert_equal(1, assert_errors_site("p([1, 2].size)\n", construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_an_array_across_lines
      source = "p([\n  1,\n  2,\n])\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_an_array_holding_a_heredoc
      source = "p([<<~A, 2])\n  hi\nA\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_a_bracketed_array_on_the_right_of_a_multiple_assignment
      source = "a, b = [1, 2]\np [a, b]\n"

      assert_equal(2, assert_errors_site(source, construct_errors, holder: Prism::ArrayNode).size)
    end

    def test_a_constructor_with_a_size
      assert_equal(1, assert_errors_site("p(Array.new(3, 0))\n", construct_errors, holder: Prism::CallNode).size)
    end

    def test_a_constructor_with_a_block
      assert_equal(1, assert_errors_site("p(Array.new(3) { |i| i })\n", construct_errors, holder: Prism::CallNode).size)
    end

    def test_a_constructor_with_no_parentheses
      assert_equal(1, assert_errors_site("p Array.new 3, 0\n", construct_errors, holder: Prism::CallNode).size)
    end
  end
end
