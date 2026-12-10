# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/regex"
require_relative("../../../../../support/construct_errors_sites")

module PokaYokeMutation
  class RegexInstrumentedTest < Minitest::Test
    include SiteCase
    include ConstructErrorsSites

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::Regex
    end

    def assert_sites(count, source, holder: Prism::RegularExpressionNode, warnings: true)
      assert_equal(count, assert_errors_site(source, construct_errors, holder:, warnings:).size)
    end

    def test_a_regexp_literal
      assert_sites(6, "p(['12', 'a12', '12a', \"1\\n2\", \"x\\n12\\nx\"].map { |s| s.match?(/^\\d+$/) })\n")
    end

    def test_a_regexp_literal_with_flags
      assert_sites(2, "p(['A', 'bA', \"b\\nA\"].map { |s| s.match?(/^a/i) })\n")
    end

    def test_a_regexp_literal_with_other_delimiters
      assert_sites(4, "p(['a/b', 'xa/b', 'a/bx', \"x\\na/b\", \"a/b\\nx\"].map { |s| s.match?(%r{^a/b$}) })\n")
    end

    def test_a_regexp_literal_that_declares_a_local_by_a_named_capture
      source = "['a', 'ba', \"b\\na\"].each { |s| p(/(?<x>^a)/ =~ s) }\n"

      assert_sites(2, source, holder: Prism::MatchWriteNode)
    end

    # Each kind of condition below matches the literal against $_, so each
    # program sets $_ to the strings that tell the six red rabbits of the literal
    # from the original. Ruby gives the literal its meaning only where it stands
    # in the condition, so the switch goes on the whole conditional, and Ruby
    # warns about the literal once for each branch of the switch.
    INPUTS = %q(['12', 'a12', '12a', "1\\n2", "x\\n12\\nx"])
    private_constant(:INPUTS)

    def assert_condition(count, body, holder:)
      assert_sites(count, "p(#{INPUTS}.map { |s| $_ = s; #{body} })\n", holder:, warnings: false)
    end

    def test_a_regexp_literal_as_the_condition_of_an_if
      assert_condition(6, "if /^\\d+$/ then :y else :n end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_as_the_condition_of_an_unless
      assert_condition(6, "unless /^\\d+$/ then :n else :y end", holder: Prism::UnlessNode)
    end

    def test_a_regexp_literal_as_the_condition_of_an_elsif
      assert_condition(6, "if false then :z elsif /^\\d+$/ then :y else :n end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_as_the_condition_of_a_while
      assert_condition(6, "while /^\\d+$/ do break :y end", holder: Prism::WhileNode)
    end

    def test_a_regexp_literal_as_the_condition_of_an_until
      assert_condition(6, "until /^\\d+$/ do break :n end", holder: Prism::UntilNode)
    end

    def test_a_regexp_literal_as_the_condition_of_a_ternary
      assert_condition(6, "/^\\d+$/ ? :y : :n", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_as_the_condition_of_a_modifier
      assert_condition(6, ":y if /^\\d+$/", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_with_flags_as_a_condition
      source = "p(['A', 'bA', \"b\\nA\"].map { |s| $_ = s; if /^a/i then :y else :n end })\n"

      assert_sites(2, source, holder: Prism::IfNode, warnings: false)
    end

    def test_a_regexp_literal_under_not_as_a_condition
      assert_condition(6, "if not /^\\d+$/ then :n else :y end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_under_bang_as_a_condition
      assert_condition(6, "if !/^\\d+$/ then :n else :y end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_under_and_as_a_condition
      assert_condition(6, "if s && /^\\d+$/ then :y else :n end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_under_or_as_a_condition
      assert_condition(6, "if !s || /^\\d+$/ then :y else :n end", holder: Prism::IfNode)
    end

    def test_a_regexp_literal_in_parentheses_as_a_condition
      assert_condition(6, "if (/^\\d+$/) then :y else :n end", holder: Prism::IfNode)
    end

    def test_a_pattern_given_to_regexp_new
      assert_sites(4, "p(['a', 'ba', \"a\\nb\", \"b\\na\", 'ab'].map { |s| s.match?(Regexp.new('^a$')) })\n", holder: Prism::StringNode)
    end

    def test_a_pattern_with_a_quantifier_and_a_group
      assert_sites(3, "p(['ab', 'abab', 'xab', 'abx'].map { |s| s.match?(/\\A(ab)+\\z/) })\n")
    end

    # The heredoc's body lies on the lines after the call, so the red rabbits change
    # the body, and each program ends the call's line first. An extended pattern
    # takes the line break at the end of a heredoc's body for white space.
    def assert_heredoc(opener, body, holder:)
      source = "p(#{INPUTS}.map { |s| s.match?(Regexp.new(#{opener}, Regexp::EXTENDED)) })\n#{body}"

      assert_sites(6, source, holder:)
    end

    def test_a_pattern_given_to_regexp_new_as_a_heredoc
      assert_heredoc("<<~RE", "  ^\\\\d+$\nRE\n", holder: Prism::StringNode)
    end

    def test_a_pattern_given_to_regexp_new_as_a_heredoc_of_several_lines_with_no_escapes
      assert_heredoc("<<~'RE'", "  ^\\d+  # digits\n  $\nRE\n", holder: Prism::InterpolatedStringNode)
    end

    def test_a_pattern_given_to_regexp_new_as_a_heredoc_with_no_indentation
      assert_heredoc("<<RE", "^\\\\d+$\nRE\n", holder: Prism::StringNode)
    end
  end
end
