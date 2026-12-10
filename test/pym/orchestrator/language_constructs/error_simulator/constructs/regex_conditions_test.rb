# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/regex"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  # Prism makes a regexp literal that stands as a condition a MatchLastLineNode,
  # which Ruby matches against $_.
  class RegexConditionsTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    CONDITIONS = [
      "if /^a$/\n  1\nend",
      "unless /^a$/\n  1\nend",
      "while /^a$/\n  break\nend",
      "until /^a$/\n  break\nend",
      "/^a$/ ? 1 : 2",
      "x = 1 if /^a$/",
      "x = !/^a$/",
      "if not /^a$/\n  1\nend",
      "if y && /^a$/\n  1\nend",
      "if y || /^a$/\n  1\nend",
      "if (/^a$/)\n  1\nend",
      "if y\n  1\nelsif /^a$/\n  2\nend",
    ].freeze
    private_constant(:CONDITIONS)

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::Regex
    end

    def test_simulates_errors_in_a_literal_in_a_condition_as_it_does_in_one_anywhere
      expected = replacements("/^a$/")

      assert_equal(CONDITIONS.map { expected }, CONDITIONS.map { |source| replacements(source) })
    end

    def test_keeps_the_flags_and_the_delimiters
      sources = ["if /^a/imx\n  1\nend", "if %r{^a}i\n  1\nend"]

      assert_equal(["/a/imx", "%r{a}i"], sources.map { |source| replacements(source).first })
    end

    def test_makes_no_red_rabbit_of_a_literal_with_interpolation
      assert_empty(replacements("if /^\#{x}$/\n  1\nend"))
    end
  end
end
