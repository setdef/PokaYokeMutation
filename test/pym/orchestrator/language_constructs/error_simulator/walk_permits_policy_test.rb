# frozen_string_literal: true

require_relative("../../../../support/permits_walk")
require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")

module PokaYokeMutation
  class WalkPermitsPolicyTest < Minitest::Test
    parallelize_me!

    include PermitsWalk

    def test_a_comment_wins_over_the_exclusion_of_the_language_construct_for_the_reason
      source = "# pym permit next-line Nines: because\nx = 1\n"
      policy = SilentPolicy.of(permitted: ["Nines"])

      assert_equal(["because"], walk(source, nines, policy:).ignored.map(&:reason))
    end

    def test_a_language_construct_whose_permit_ended_is_still_ignored_when_it_is_permitted
      source = "# pym permit all\n# pym end permit all\nx = 1\n"
      policy = SilentPolicy.of(permitted: ["Nines"])

      assert_equal(
        ['Ignored under a deviation permit: the permit option lists "Nines".'],
        walk(source, nines, policy:).ignored.map(&:reason)
      )
    end

    def test_an_ignored_red_rabbit_never_removes_a_live_one_that_gives_the_same_file
      source = "# pym permit next-line First\nx = 1\n"
      found = walk(source, integers("First", "9"), integers("Second", "9"))

      assert_equal(%w[Second], found.red_rabbits.map(&:construct_name))
      assert_equal([1], found.ignored.map { |result| result.red_rabbit.id })
    end

    def test_an_ignored_red_rabbit_does_not_keep_a_fallbacks_red_rabbit_from_being_made
      source = "# pym permit next-line Nines\nf(1)\n"
      policy = SilentPolicy.of(fallbacks: [CALLS])
      found = walk(source, CALLS, nines, policy:)

      assert_equal(%w[Calls], found.red_rabbits.map(&:construct_name))
      assert_equal(%w[Nines], found.ignored.map { |each| each.red_rabbit.construct_name })
    end

    def test_numbers_the_ignored_and_live_red_rabbits_together
      found = walk("# pym permit next-line all\nx = 1\ny = 2\n", nines)

      assert_equal([1], found.ignored.map { |result| result.red_rabbit.id })
      assert_equal([2], found.red_rabbits.map(&:id))
    end

    def test_marks_the_equality_red_rabbits_of_a_line_and_leaves_its_conditional_red_rabbits_live
      source = "# pym permit next-line EqualityOperator: at FREE_HOURS both branches give 0\n" \
        "fee = (hours > FREE_HOURS) ? (hours - FREE_HOURS) * RATE : 0\n"
      parsed = Orchestrator::LanguageConstructs::ErrorSimulator::ParsedFile.of("lib/fee.rb", Prism.parse(source))
      found = Orchestrator::LanguageConstructs::ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of)

      assert_equal(%w[EqualityOperator EqualityOperator], found.ignored.map { |each| each.red_rabbit.construct_name })
      assert_equal(["at FREE_HOURS both branches give 0"] * 2, found.ignored.map(&:reason))
      assert_includes(found.red_rabbits.map(&:construct_name), "ConditionalExpression")
    end
  end
end
