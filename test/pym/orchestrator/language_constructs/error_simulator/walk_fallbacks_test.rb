# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require_relative("../../../../support/fake_construct_errors")

module PokaYokeMutation
  class WalkFallbacksTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    CALLS = FakeConstructErrors.new("Calls") do |node, _ancestors|
      node.is_a?(Prism::CallNode) ? [ErrorSimulator::Edit.over(node.location, "nil")] : []
    end
    private_constant(:CALLS)

    RENAMES = FakeConstructErrors.new("Renames") do |node, _ancestors|
      node.is_a?(Prism::CallNode) ? [ErrorSimulator::Edit.over(node.message_loc, "g")] : []
    end
    private_constant(:RENAMES)

    def integers(name, to)
      FakeConstructErrors.new(name) do |node, _ancestors|
        node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, to)] : []
      end
    end

    def walk(source, *simulated_errors, fallbacks:)
      policy = SilentPolicy.of(fallbacks:)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, policy:).red_rabbits
    end

    def default_walk(source)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of).red_rabbits
    end

    def summary(red_rabbits)
      red_rabbits.map { |each| [each.id, each.construct_name, each.start_offset, each.replacement] }
    end

    def test_makes_a_fallbacks_red_rabbit_where_no_other_red_rabbit_is
      assert_equal(
        [[1, "Calls", 0, "nil"]],
        summary(walk("f(:a)\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS]))
      )
    end

    def test_leaves_out_a_fallbacks_red_rabbit_where_another_red_rabbit_is_inside_its_site
      red_rabbits = walk("f(1)\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS])

      assert_equal([[1, "Nines", 2, "9"]], summary(red_rabbits))
    end

    def test_leaves_out_a_fallbacks_red_rabbit_where_other_errors_have_a_red_rabbit_on_its_site
      red_rabbits = walk("f(:a)\n", CALLS, RENAMES, fallbacks: [CALLS])

      assert_equal([[1, "Renames", 0, "g"]], summary(red_rabbits))
    end

    def test_leaves_out_a_fallbacks_red_rabbit_where_another_of_its_own_is_inside_its_site
      assert_equal([[1, "Calls", 2, "nil"]], summary(walk("f(h(:a))\n", CALLS, fallbacks: [CALLS])))
    end

    def test_keeps_a_fallbacks_red_rabbit_where_the_other_red_rabbits_are_outside_its_site
      red_rabbits = walk("x = [f(:a), 1]\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS])

      assert_equal([[1, "Calls", 5, "nil"], [2, "Nines", 12, "9"]], summary(red_rabbits))
    end

    def test_counts_a_red_rabbit_in_the_body_of_a_heredoc_as_inside_the_call_that_holds_the_heredoc
      # The body lies after the call's last byte, but in the call's tree.
      red_rabbits = walk("f(<<~A)\n  \#{1}\nA\n", CALLS, integers("Nines", "9"), fallbacks: [CALLS])

      assert_equal(%w[Nines], red_rabbits.map(&:construct_name))
    end

    def test_keeps_every_red_rabbit_of_errors_that_are_not_a_fallback
      red_rabbits = walk("f(1)\n", CALLS, integers("Nines", "9"), fallbacks: [])

      assert_equal(%w[Calls Nines], red_rabbits.map(&:construct_name))
    end

    def test_makes_call_expression_a_fallback_by_default
      red_rabbits = default_walk("validate\nnotify(\"saved\")\n")

      assert_equal([[1, "CallExpression", 0, "nil"], [2, "StringLiteral", 16, '""']], summary(red_rabbits))
    end

    def test_keeps_the_block_statement_red_rabbit_where_a_call_removal_would_give_the_same_file
      red_rabbits = default_walk("def save\n  write\nend\n")

      assert_equal(%w[BlockStatement], red_rabbits.map(&:construct_name))
    end

    def test_leaves_out_a_type_signature_and_everything_in_its_block
      assert_empty(default_walk("sig { void }\n"))
    end
  end
end
