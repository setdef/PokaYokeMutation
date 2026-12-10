# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/patterns/least_indentation"

module PokaYokeMutation
  class LeastIndentationTest < Minitest::Test
    parallelize_me!

    def indentation(text)
      Orchestrator::LanguageConstructs::ErrorSimulator::Patterns::LeastIndentation.of(text)
    end

    def test_is_the_width_of_the_least_indented_line
      assert_equal(2, indentation("    a\n  b\n      c\n"))
    end

    def test_leaves_out_a_line_of_white_space_only
      assert_equal(3, indentation("   a\n \n\t\n    b\n"))
    end

    def test_takes_a_tab_to_the_next_multiple_of_eight
      assert_equal([8, 8, 9], [indentation("\ta\n"), indentation(" \ta\n"), indentation("\t a\n")])
    end

    def test_is_zero_for_a_line_at_the_margin_and_for_text_with_no_line_of_its_own
      assert_equal([0, 0], [indentation("  a\nb\n"), indentation(" \n\n")])
    end
  end
end
