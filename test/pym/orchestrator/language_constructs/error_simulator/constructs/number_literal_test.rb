# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/number_literal"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class NumberLiteralTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::NumberLiteral
    end

    def test_is_named_for_the_report
      assert_equal("NumberLiteral", construct_errors.name)
    end

    def test_an_integer_other_than_zero_becomes_zero
      assert_equal(%w[0 0 0], ["3", "1_000", "-1"].flat_map { |source| replacements(source) })
    end

    def test_an_integer_in_another_base_becomes_zero_in_decimal
      assert_equal(%w[0 0 0 0], %w[0x1F 0b101 0o17 017].flat_map { |source| replacements(source) })
    end

    def test_a_zero_integer_becomes_one
      assert_equal(%w[1 1 1 1 1], ["0", "-0", "+0", "0x0", "00"].flat_map { |source| replacements(source) })
    end

    def test_a_float_other_than_zero_becomes_zero
      assert_equal(["0.0", "0.0", "0.0"], ["0.1", "1e3", "-2.5"].flat_map { |source| replacements(source) })
    end

    def test_a_zero_float_becomes_one
      assert_equal(["1.0", "1.0", "1.0"], ["0.0", "-0.0", "0e0"].flat_map { |source| replacements(source) })
    end

    def test_a_rational_other_than_zero_becomes_zero
      assert_equal(%w[0r 0r 0r], ["0.5r", "3r", "-1r"].flat_map { |source| replacements(source) })
    end

    def test_a_zero_rational_becomes_one
      assert_equal(%w[1r 1r], ["0r", "0.0r"].flat_map { |source| replacements(source) })
    end

    def test_an_imaginary_number_other_than_zero_becomes_zero_of_the_same_kind
      assert_equal(["0i", "0.0i", "0ri", "0i"], ["2i", "2.5i", "3ri", "-2i"].flat_map { |source| replacements(source) })
    end

    def test_a_zero_imaginary_number_becomes_one_of_the_same_kind
      assert_equal(["1i", "1.0i", "1ri"], ["0i", "0.0i", "0ri"].flat_map { |source| replacements(source) })
    end

    def test_the_number_inside_an_imaginary_literal_gets_no_red_rabbit_of_its_own
      assert_equal(1, edits("2i").size)
    end

    def test_the_edit_covers_the_whole_literal_with_its_sign
      edit = edits("ok = -1.5\n").first

      assert_equal([5, 9, "0.0"], [edit.start_offset, edit.end_offset, edit.replacement])
    end

    def test_the_red_rabbit_is_the_whole_file_with_the_number_changed
      assert_equal(["first = rows[1]\n"], changed("first = rows[0]\n"))
    end

    def test_makes_a_red_rabbit_of_each_number_in_the_order_of_the_tree
      assert_equal(%w[1 0], replacements("rows[0..2]"))
    end

    def test_a_number_that_is_a_receiver_becomes_zero
      assert_equal(["0"], replacements("3.times"))
    end

    def test_makes_no_red_rabbit_of_a_node_that_is_not_a_number_literal
      assert_empty(edits("a = b\n\"10\"\n:a\n__LINE__\n$1\n"))
    end
  end
end
