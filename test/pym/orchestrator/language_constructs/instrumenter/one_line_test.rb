# frozen_string_literal: true

require_relative("../../../../support/running_syntax")
require_relative("../../../../test_helper")
require "pym/orchestrator/language_constructs/instrumenter"

module PokaYokeMutation
  class OneLineTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    parallelize_me!

    def one_line(source)
      parsed = Prism.parse(source)
      statement = parsed.value.statements.body.first
      Instrumenter::OneLine.of(block_given? ? yield(statement) : statement, parsed, RunningSyntax::SYNTAX)
    end

    def test_a_definition_goes_on_one_line
      assert_equal("def total(a, b) a.+(b); end", one_line("def total(a, b)\n  a + b\nend\n"))
    end

    def test_an_array_and_a_hash_end_with_a_space_before_their_brackets
      assert_equal("[ 1, { a: 2 } ]", one_line("[\n  1,\n  { a: 2 }\n]\n"))
    end

    def test_a_yield_goes_on_one_line_inside_its_method
      assert_equal("if a; yield; end", one_line("def g\n  if a\n    yield\n  end\nend\n") { |g| g.body.body.first })
    end

    def test_a_regexp_with_a_line_break_has_no_line
      assert_nil(one_line("/a\nb/x\n"))
    end

    def test_code_in_a_file_that_does_not_parse_around_it_has_no_line
      assert_nil(one_line("x = [\n  1\n]\ny = (\n", &:value), "The file doesn't parse with the joined line in it.")
    end

    def test_a_node_with_an_endless_range_goes_on_one_line
      # refract adds a pair of parentheses around an endless range each time it
      # formats one, so the joined line formats to more parentheses than the
      # lines it came from do. The line counts when it formats as those lines
      # do once they have been parsed and formatted again.
      assert_equal("[ s.[](((2..))) ]", one_line("[\n  s[2..]\n]\n"))
    end

    def test_a_node_with_several_endless_ranges_goes_on_one_line
      assert_equal("[ a.[](((1..))), b.[](((2..))) ]", one_line("[\n  a[1..]\n  b[2..]\n]\n"))
    end
  end
end
