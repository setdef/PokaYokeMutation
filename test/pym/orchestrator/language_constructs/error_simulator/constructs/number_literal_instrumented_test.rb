# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/number_literal"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class NumberLiteralInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::NumberLiteral
    end

    def test_an_integer_and_a_zero
      assert_equal(2, assert_errors_site("p(3, 0)\n", construct_errors, holder: Prism::IntegerNode).size)
    end

    def test_a_float_a_rational_and_an_imaginary_number
      source = "p(0.5, 0.5r, 2.5i)\n"
      holders = [Prism::FloatNode, Prism::RationalNode, Prism::ImaginaryNode]

      assert_equal(3, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_a_negative_integer
      assert_equal(1, assert_errors_site("p(-1)\n", construct_errors, holder: Prism::IntegerNode).size)
    end

    def test_an_index
      source = "rows = [5, 6]\np rows, rows[0]\n"

      assert_equal(3, assert_errors_site(source, construct_errors, holder: Prism::IntegerNode).size)
    end

    def test_an_integer_that_is_a_receiver
      source = "x = []\n3.times { |i| x << i }\np x\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::IntegerNode).size)
    end

    def test_a_default_value_of_a_parameter
      source = "def f(n = 2) = n\np f\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::IntegerNode).size)
    end

    def test_an_integer_in_a_case_in_pattern
      source = "x = 1\np(case x\n  in 1 then 2\n  else :other\n  end)\n"
      holders = [Prism::IntegerNode, Prism::CaseMatchNode, Prism::IntegerNode]

      assert_equal(3, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_an_endpoint_of_a_flip_flop
      # Ruby compares an integer endpoint of a flip-flop with $., and warns
      # once for each branch of the switch.
      source = "[2, 3, 5].each { |n| $. = n; p((2..3) ? n : n * 10) }\n"
      holders = [*[Prism::IntegerNode] * 3, Prism::IfNode, Prism::IfNode, Prism::IntegerNode]

      assert_equal(6, assert_errors_site(source, construct_errors, holder: holders, warnings: false).size)
    end
  end
end
