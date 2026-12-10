# frozen_string_literal: true

require_relative("../../../../support/permits_walk")
require_relative("../../../../test_helper")
require "stringio"

module PokaYokeMutation
  # This class runs serially because its tests capture standard output and standard error, which every thread shares.
  class WalkPermitsScopesTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    include PermitsWalk

    def test_an_end_permit_comment_turns_the_language_constructs_back_on_from_its_line
      source = "# pym permit Nines\nx = 1\n# pym end permit Nines\ny = 2\n"

      assert_equal(["2"], live(source))
      assert_equal(["1"], ignored(source).map(&:first))
    end

    def test_an_end_permit_comment_for_other_language_constructs_leaves_the_permitted_ones_off
      source = "# pym permit Nines\n# pym end permit Zeros\nx = 1\n"

      assert_empty(live(source))
    end

    def test_all_permits_and_ends_the_permit_of_every_language_construct
      source = "# pym permit all\nx = 1\n# pym end permit all\ny = 2\n"

      assert_equal(["2"], live(source, nines, integers("Zeros", "0")).uniq)
    end

    def test_the_latest_comment_that_covers_a_red_rabbit_decides
      source = "# pym end permit all\n# pym permit all: first\n# pym end permit Nines\n" \
        "# pym permit next-line Nines: last\nx = 1\n"

      assert_equal([%w[1 last]], ignored(source))
    end

    def test_a_next_line_end_permit_turns_the_language_constructs_back_on_for_that_line_only
      source = "# pym permit all\n# pym end permit next-line all\nx = 1\ny = 2\n"

      assert_equal(["1"], live(source))
      assert_equal(["2"], ignored(source).map(&:first))
    end

    def test_names_match_without_regard_to_letter_case_and_a_list_may_have_spaces
      source = "# pym permit next-line nINES , Zeros\nx = 1\n"

      assert_empty(live(source, nines))
      assert_equal(1, ignored(source).size)
    end

    def test_a_comment_names_the_language_constructs_it_covers_and_leaves_the_others_live
      source = "# pym permit next-line Zeros\nx = 1\n"
      found = walk(source, nines, integers("Zeros", "0"))

      assert_equal(%w[Nines], found.red_rabbits.map(&:construct_name))
      assert_equal(%w[Zeros], found.ignored.map { |result| result.red_rabbit.construct_name })
    end

    def test_the_pattern_allows_no_space_after_the_hash
      assert_empty(live("#pym permit next-line Nines\nx = 1\n"))
    end

    def test_a_comment_that_does_not_match_the_pattern_is_an_ordinary_comment
      ["# @pym permit next-line all", "#  pym permit next-line all", "# pym permit"].each do |comment|
        assert_equal(["1"], live("#{comment}\nx = 1\n"), comment)
      end
    end

    def warned(source)
      warnings = StringIO.new
      red_rabbits = walk(source, nines, policy: ErrorSimulator::Policy.new(log: Orchestrator::Log.new(warnings))).red_rabbits

      [red_rabbits.map { |red_rabbit| source.byteslice(red_rabbit.start_offset, 1) }, warnings.string]
    end

    def test_next_line_with_a_space_names_one_unknown_language_construct_so_the_red_rabbits_stay_live
      live, err = warned("# pym permit next line Nines\nx = 1\n")

      assert_equal(["1"], live)
      assert_match(%r{\Alib/a.rb:1: warning: .*"next line Nines"}, err)
    end

    def test_a_name_that_no_language_construct_has_writes_a_warning_with_the_file_and_the_line_and_the_rest_applies
      live, err = warned("x = a\n# pym permit next-line Nope, Nines\ny = 1\n")

      assert_empty(live)
      assert_equal(1, err.lines.size)
      assert_match(
        %r{\Alib/a.rb:2: warning: "Nope" isn't the name of a language construct, .*valid names are Nines\.},
        err
      )
    end

    def test_names_that_every_language_construct_has_write_no_warning
      _, err = warned("# pym permit next-line nines, ALL\nx = 1\n")

      assert_empty(err)
    end

    def test_a_walk_whose_log_is_standard_error_writes_the_warning_to_standard_error_and_a_given_stream_none
      source = "# pym permit next-line Nope\nx = 1\n"
      out, err = capture_io { walk(source, nines, policy: ErrorSimulator::Policy.new(log: Orchestrator::Log.new($stderr))).red_rabbits }
      _, given = capture_io { warned(source) }

      assert_equal([["", true], ""], [[out, err.start_with?("lib/a.rb:1: warning:")], given])
    end
  end
end
