# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/reporters/ink"

module PokaYokeMutation
  class InkTest < Minitest::Test
    parallelize_me!

    def test_wraps_text_in_the_escape_sequence_of_a_color
      ink = Orchestrator::Reporters::Ink.new(enabled: true)

      assert_equal(
        ["\e[31mx\e[39m", "\e[32mx\e[39m", "\e[33mx\e[39m", "\e[36mx\e[39m", "\e[90mx\e[39m"],
        %i[red green yellow cyan grey].map { |color| ink.paint(color, "x") }
      )
    end

    def test_leaves_text_as_it_is_when_color_is_off
      assert_equal("x", Orchestrator::Reporters::Ink.new(enabled: false).paint(:red, "x"))
    end

    def test_refuses_a_color_it_does_not_have_even_when_color_is_off
      assert_raises(ArgumentError) { Orchestrator::Reporters::Ink.new(enabled: false).paint(:magenta, "x") }
    end
  end
end
