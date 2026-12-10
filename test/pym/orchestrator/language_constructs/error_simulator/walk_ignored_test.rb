# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require_relative("../../../../support/fake_construct_errors")

module PokaYokeMutation
  class WalkIgnoredTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    CALLS = FakeConstructErrors.new("Calls") do |node, _ancestors|
      node.is_a?(Prism::CallNode) ? [ErrorSimulator::Edit.over(node.location, "nil")] : []
    end
    private_constant(:CALLS)

    def integers(name, to)
      FakeConstructErrors.new(name) do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, to)] : []
      end
    end

    def walk(source, *simulated_errors, first_id: 1, fallbacks: [], permitted: [])
      policy = SilentPolicy.of(fallbacks:, permitted:)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, first_id:, policy:)
    end

    def test_makes_the_red_rabbits_of_a_permitted_language_construct_ignored_with_the_reason
      ignored = walk("x = 1\n", integers("Nines", "9"), permitted: ["Nines"]).ignored

      assert_equal(
        [[1, "Nines", 'Ignored under a deviation permit: the permit option lists "Nines".']],
        ignored.map { |result| [result.red_rabbit.id, result.red_rabbit.construct_name, result.reason] }
      )
    end

    def test_leaves_an_ignored_red_rabbit_out_of_the_live_red_rabbits
      found = walk("x = [1, 2]\n", integers("Nines", "9"), integers("Zeros", "0"), permitted: ["Nines"])

      assert_equal(%w[Zeros Zeros], found.red_rabbits.map(&:construct_name))
    end

    def test_numbers_the_live_and_ignored_red_rabbits_together_in_the_order_of_the_language_constructs
      found = walk("x = 1\n", integers("Nines", "9"), integers("Zeros", "0"), first_id: 5, permitted: ["Nines"])

      assert_equal([6], found.red_rabbits.map(&:id))
      assert_equal([5], found.ignored.map { |result| result.red_rabbit.id })
    end

    def test_ignores_nothing_when_no_language_construct_is_permitted
      assert_empty(walk("x = 1\n", integers("Nines", "9")).ignored)
    end

    def test_matches_a_name_exactly_with_its_letter_case
      found = walk("x = 1\n", integers("Nines", "9"), permitted: %w[nines NINES])

      assert_equal(%w[Nines], found.red_rabbits.map(&:construct_name))
    end

    def test_an_ignored_red_rabbit_never_removes_a_live_one_that_gives_the_same_file
      found = walk("x = 1\n", integers("First", "9"), integers("Second", "9"), permitted: ["First"])

      assert_equal([[2, "Second"]], found.red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.construct_name] })
      assert_equal([1], found.ignored.map { |result| result.red_rabbit.id })
    end

    def test_keeps_two_ignored_red_rabbits_that_give_the_same_file
      found = walk("x = 1\n", integers("First", "9"), integers("Second", "9"), permitted: %w[First Second])

      assert_equal([1, 2], found.ignored.map { |result| result.red_rabbit.id })
    end

    def test_makes_no_ignored_red_rabbit_that_gives_the_original_file
      assert_empty(walk("x = 1\n", integers("Ones", "1"), permitted: ["Ones"]).ignored)
    end

    def test_an_ignored_red_rabbit_does_not_keep_a_fallbacks_red_rabbit_from_being_made
      found = walk("f(1)\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS], permitted: ["Nines"])

      assert_equal(%w[Calls], found.red_rabbits.map(&:construct_name))
      assert_equal(%w[Nines], found.ignored.map { |result| result.red_rabbit.construct_name })
    end

    def test_makes_a_permitted_fallbacks_red_rabbit_ignored_where_no_live_red_rabbit_is
      found = walk("f(:a)\n", CALLS, fallbacks: [CALLS], permitted: ["Calls"])

      assert_empty(found.red_rabbits)
      assert_equal(%w[Calls], found.ignored.map { |result| result.red_rabbit.construct_name })
    end

    def test_makes_no_permitted_fallbacks_red_rabbit_where_a_live_red_rabbit_is_inside_its_site
      found = walk("f(1)\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS], permitted: ["Calls"])

      assert_empty(found.ignored)
      assert_equal(%w[Nines], found.red_rabbits.map(&:construct_name))
    end
  end
end
