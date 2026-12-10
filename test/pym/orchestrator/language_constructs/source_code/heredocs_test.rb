# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/source_code/heredocs"

module PokaYokeMutation
  # Checks which heredocs `Heredocs.in` finds in a tree of Prism nodes.
  class HeredocsTest < Minitest::Test
    SourceCode = Orchestrator::LanguageConstructs::SourceCode
    private_constant(:SourceCode)

    parallelize_me!

    def opened_in?(source)
      SourceCode::Heredocs.in(Prism.parse(source).value.statements.body.first).any?
    end

    def test_a_heredoc_opener_is_a_heredoc
      assert(opened_in?("<<~TEXT\n  a\nTEXT\n"))
    end

    def test_an_interpolated_heredoc_opener_is_a_heredoc
      assert(opened_in?("<<~TEXT\n  \#{a}\nTEXT\n"))
    end

    def test_a_backtick_heredoc_opener_is_a_heredoc
      assert(opened_in?("<<~`CMD`\n  ls\nCMD\n"))
    end

    def test_an_interpolated_backtick_heredoc_opener_is_a_heredoc
      assert(opened_in?("<<~`CMD`\n  ls \#{a}\nCMD\n"))
    end

    def test_an_opener_inside_a_call_is_held
      assert(opened_in?("foo(1, bar(<<~TEXT))\n  a\nTEXT\n"))
    end

    def test_an_opener_in_the_receiver_of_a_call_is_held
      assert(opened_in?("<<~TEXT.strip\n  a\nTEXT\n"))
    end

    def test_a_string_with_no_opener_is_no_heredoc
      sources = ["'a'", "\"a\#{b}\"", "`ls`", "`ls \#{b}`", "foo('a', \"b\")", "%q(a)", "?a"]

      assert_equal([false] * 7, sources.map { |source| opened_in?(source) })
    end

    def test_a_node_with_no_string_is_no_heredoc
      assert_equal([false, false], ["a", "foo(1, b)"].map { |source| opened_in?(source) })
    end

    def test_the_heredocs_of_a_tree_are_in_the_order_of_their_openers
      tree = Prism.parse("a(<<~ONE, <<~TWO)\n  1\nONE\n  2\nTWO\nb(<<~THREE)\n  3\nTHREE\n").value

      assert_equal(["<<~ONE", "<<~TWO", "<<~THREE"], SourceCode::Heredocs.in(tree).map(&:slice))
    end

    def test_a_tree_with_no_heredoc_has_none
      assert_empty(SourceCode::Heredocs.in(Prism.parse("a('b', `c`)").value))
    end
  end
end
