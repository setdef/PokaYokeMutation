# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/object_literal"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class ObjectLiteralInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::ObjectLiteral
    end

    def test_a_hash_literal
      assert_equal(1, assert_errors_site("p({ rate: 0.1, cap: 50 })\n", construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_with_rockets
      assert_equal(1, assert_errors_site("p({ 'rate' => 0.1 })\n", construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_assigned_to_a_variable
      source = "h = { a: 1 }\np h\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_that_is_a_receiver
      assert_equal(1, assert_errors_site("p({ a: 1 }.size)\n", construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_inside_a_hash
      source = "p({ a: { b: 1 } })\n"

      assert_equal(2, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_across_lines
      source = "p({\n  a: 1,\n  b: 2,\n})\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_that_is_a_keyword_arguments_value
      source = "def f(opts:) = opts\np f(opts: { a: 1 })\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_holding_a_heredoc
      source = "p({ a: <<~A })\n  hi\nA\n"

      assert_equal(1, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end

    def test_a_hash_with_a_double_splat
      source = "defaults = { a: 1 }\np({ **defaults, b: 2 })\n"

      assert_equal(2, assert_errors_site(source, construct_errors, holder: Prism::HashNode).size)
    end
  end
end
