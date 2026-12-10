# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/permits/comment"

module PokaYokeMutation
  # A permit comment is StrykerJS's disable comment, with Ruby's `#` in front and
  # `pym permit` and `pym end permit` for `Stryker disable` and `Stryker restore`
  # (issue 0007).
  class PermitsCommentTest < Minitest::Test
    parallelize_me!

    Code = Struct.new(:next_code) do
      def after(_line)
        next_code
      end
    end
    private_constant(:Code)

    Candidate = Struct.new(:line, :construct_name)
    private_constant(:Candidate)

    NO_REASON = "Ignored under a deviation permit comment that doesn't have a reason."
    private_constant(:NO_REASON)

    def covers?(comment, name, line)
      comment.covers?(Candidate.new(line, name))
    end

    def parse(text, line: 3, next_code: 4)
      Orchestrator::LanguageConstructs::ErrorSimulator::Permits::Comment.parse(text, line, Code.new(next_code))
    end

    def test_takes_a_list_of_names_and_a_reason_after_a_colon
      comment = parse(" pym permit next-line EqualityOperator, StringLiteral: both are equivalent here")

      assert_equal(%w[EqualityOperator StringLiteral], comment.names.values)
      assert_equal("both are equivalent here", comment.reason)
    end

    def test_gives_the_default_reason_when_the_comment_has_none
      assert_equal(NO_REASON, parse(" pym permit all").reason)
    end

    def test_gives_the_default_reason_when_the_reason_is_only_whitespace
      assert_equal(NO_REASON, parse(" pym permit all:  ").reason)
    end

    def test_keeps_a_colon_inside_the_reason
      assert_equal("see: the ticket", parse(" pym permit all: see: the ticket").reason)
    end

    def test_an_end_permit_comment_has_no_reason
      assert_nil(parse(" pym end permit all: why").reason)
    end

    def test_accepts_no_space_after_the_hash_and_one_whitespace_character
      assert_equal(["all"], parse("pym permit all").names.values)
      assert_equal(["all"], parse("\tpym permit all").names.values)
    end

    def test_is_an_ordinary_comment_when_anything_comes_before_pym
      assert_nil(parse("  pym permit all"))
      assert_nil(parse(" @pym permit all"))
      assert_nil(parse(" See pym permit all"))
    end

    def test_is_an_ordinary_comment_when_pym_has_a_capital_letter
      assert_nil(parse(" Pym permit all"))
    end

    def test_a_disable_comment_of_stryker_mutator_is_an_ordinary_comment
      assert_nil(parse(" Stryker disable all"))
      assert_nil(parse(" Stryker restore all"))
    end

    def test_takes_exactly_one_space_in_each_keyword
      assert_nil(parse(" pym  permit all"))
      assert_nil(parse(" pym end  permit all"))
      assert_nil(parse(" pym endpermit all"))
    end

    def test_is_an_ordinary_comment_without_a_list_of_names
      assert_nil(parse(" pym permit"))
      assert_nil(parse(" pym end permit"))
      assert_nil(parse(" pym enable all"))
    end

    def test_reads_next_line_with_a_hyphen_only
      assert_equal(["next line EqualityOperator"], parse(" pym permit next line EqualityOperator").names.values)
    end

    def test_a_comment_without_next_line_covers_the_rest_of_the_file_from_its_own_line
      comment = parse(" pym permit all", line: 3)

      assert_equal([false, true, true], [2, 3, 9_999].map { |line| covers?(comment, "Nines", line) })
    end

    def test_a_next_line_comment_covers_only_the_next_line_that_holds_code
      comment = parse(" pym permit next-line all", line: 3, next_code: 6)

      assert_equal([false, true, false], [3, 6, 7].map { |line| covers?(comment, "Nines", line) })
    end

    def test_a_next_line_comment_with_no_code_after_it_covers_nothing
      comment = parse(" pym permit next-line all", next_code: nil)

      assert_equal([false, false], [3, 4].map { |line| covers?(comment, "Nines", line) })
    end

    def test_covers_the_language_constructs_it_lists_with_any_letter_case
      comment = parse(" pym permit BooleanLiteral , equalityoperator")
      covered = %w[BOOLEANLITERAL EqualityOperator StringLiteral].map { |name| covers?(comment, name, 5) }

      assert_equal([true, true, false], covered)
    end

    def test_all_covers_every_language_construct_with_any_letter_case
      assert(covers?(parse(" pym permit ALL"), "StringLiteral", 5))
    end

    def test_lists_the_names_that_no_language_construct_has
      comment = parse(" pym permit BooleanLiteral, Nope,, all")

      assert_equal(["Nope", ""], comment.unknown(%w[booleanliteral stringliteral]))
    end
  end
end
