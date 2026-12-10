# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/constructs/regex"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  class RegexHeredocTest < Minitest::Test
    parallelize_me!

    include ConstructErrorsCase

    def construct_errors
      Orchestrator::LanguageConstructs::ErrorSimulator::Constructs::Regex
    end

    def test_changes_the_body_of_a_heredoc_given_to_regexp_new_and_leaves_the_rest_of_the_source
      opener = "Regexp.new(<<~RE, Regexp::EXTENDED)\n"
      bodies = ["a  # one\n  b$\n", "\\\\Aa  # one\n  b$\n", "^a  # one\n  b\n", "^a  # one\n  b\\\\z\n"]

      assert_equal(bodies.map { |body| "#{opener}#{body}RE\n" }, changed("#{opener}  ^a  # one\n    b$\nRE\n"))
    end

    # Ruby takes the least indentation of a squiggly heredoc's lines off every
    # line, so a body that leaves each line indented would lose some of the
    # pattern's own spaces. A space written as \s is no indentation.
    def test_writes_the_indentation_of_a_squiggly_heredoc_given_to_regexp_new_so_that_ruby_keeps_it
      opener = "Regexp.new(<<~RE)\n"
      bodies = ["\n\\s a\n", "\\\\A\n  a\n"]

      assert_equal(bodies.map { |body| "#{opener}#{body}RE\n" }, changed("#{opener}  ^\n    a\nRE\n"))
    end

    # A body that quotes its terminator with ' has no escape for a space, so the
    # red rabbit that leaves every line indented is left out.
    def test_leaves_out_the_red_rabbit_of_a_squiggly_heredoc_that_quotes_its_terminator_when_ruby_would_unindent_it
      opener = "Regexp.new(<<~'RE')\n"

      assert_equal(["#{opener}\\A\n  a\nRE\n"], changed("#{opener}  ^\n    a\nRE\n"))
      assert_equal(["#{opener}\\A\n\ta\nRE\n"], changed("#{opener}\t^\n\t\ta\nRE\n"))
    end
  end
end
