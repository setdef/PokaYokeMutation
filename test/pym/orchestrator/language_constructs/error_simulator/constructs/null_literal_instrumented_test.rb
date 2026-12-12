# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/null_literal"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class NullLiteralInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::NullLiteral
    end

    def test_an_argument
      assert_equal(1, assert_errors_site("p(nil)\n", construct_errors, holder: Prism::NilNode).size)
    end

    def test_a_value_assigned_to_a_variable
      source = "x = nil\np x\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::NilNode).size)
    end

    def test_a_default_value_of_a_parameter
      source = "def f(n = nil) = n\np f\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::NilNode).size)
    end

    def test_a_value_of_a_hash
      source = "p({ a: nil })\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::NilNode).size)
    end

    def test_the_value_of_a_return
      source = "def f = (return nil)\np f\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::NilNode).size)
    end

    def test_nil_in_a_case_in_pattern
      source = "x = nil\np(case x\n  in nil then 1\n  else 2\n  end)\n"
      holders = [Prism::NilNode, Prism::CaseMatchNode]

      assert_equal(2, assert_errors_site(source, construct_errors, holder: holders).size)
    end

    def test_nil_after_the_keyword_of_a_when
      source = "x = nil\np(case x\n  when nil then 1\n  else 2\n  end)\n"

      assert_equal(2, assert_errors_site(source, construct_errors, holder: Prism::NilNode).size)
    end
  end
end
