# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/plain_string"

module PokaYokeMutation
  class PlainStringTest < Minitest::Test
    parallelize_me!

    def plain?(source)
      Orchestrator::LanguageConstructs::ErrorSimulator::PlainString.of?(Prism.parse(source).value.statements.body.first)
    end

    def test_a_string_is_plain
      assert(plain?('"a"'))
    end

    def test_adjacent_strings_are_plain
      assert(plain?(%("a" 'b')))
    end

    def test_a_heredoc_of_several_lines_is_plain
      assert(plain?("<<~TEXT\n  a\n  b\nTEXT\n"))
    end

    def test_a_string_with_an_interpolation_is_not_plain
      refute(plain?("\"a\#{b}\""))
    end

    def test_adjacent_strings_one_of_which_has_an_interpolation_are_not_plain
      refute(plain?("\"a\" \"b\#{c}\""))
    end

    def test_a_node_that_is_not_a_string_is_not_plain
      refute(plain?("a"))
    end
  end
end
