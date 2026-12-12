# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require_relative("../../../../support/fake_construct_errors")

module PokaYokeMutation
  class WalkCompanionsTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    CALLS = FakeConstructErrors.new("Calls") do |node, _ancestors|
      node.is_a?(Prism::CallNode) ? [ErrorSimulator::Edit.over(node.location, "nil")] : []
    end
    private_constant(:CALLS)

    SYMBOLS = FakeConstructErrors.new("Symbols") do |node, _ancestors|
      node.is_a?(Prism::SymbolNode) ? [ErrorSimulator::Edit.over(node.location, ":z")] : []
    end
    private_constant(:SYMBOLS)

    NINES = FakeConstructErrors.new("Nines") do |node, _ancestors|
      node.is_a?(Prism::IntegerNode) ? [ErrorSimulator::Edit.over(node.location, "9")] : []
    end
    private_constant(:NINES)

    def walk(source, *simulated_errors)
      policy = SilentPolicy.of(fallbacks: [CALLS], companions: [SYMBOLS])
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      ErrorSimulator::Walk.new(parsed, simulated_errors:, policy:).red_rabbits
    end

    def names(red_rabbits)
      red_rabbits.map(&:construct_name)
    end

    def test_keeps_a_fallbacks_red_rabbit_beside_a_companions_red_rabbits_in_its_argument_list
      assert_equal(%w[Calls Symbols Symbols Symbols Symbols], names(walk("f(:a, b: :c, &:d)\n", CALLS, SYMBOLS)))
    end

    def test_leaves_out_a_fallbacks_red_rabbit_where_a_companions_red_rabbit_is_in_its_receiver_or_block
      assert_equal(%w[Symbols Symbols], names(walk(":a.f\ng { :b }\n", CALLS, SYMBOLS)))
    end

    def test_leaves_out_a_fallbacks_red_rabbit_where_other_errors_have_a_red_rabbit_beside_a_companions
      assert_equal(%w[Symbols Nines], names(walk("f(:a, 1)\n", CALLS, SYMBOLS, NINES)))
    end

    def test_leaves_out_only_the_outer_fallbacks_red_rabbit_where_the_inner_one_is_beside_a_companions
      red_rabbits = walk("f(h(:a))\n", CALLS, SYMBOLS)

      assert_equal([[2, "Calls"], [4, "Symbols"]], red_rabbits.map { |each| [each.start_offset, each.construct_name] })
    end

    def test_makes_symbol_literal_a_companion_of_call_expression_by_default
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse("before_save :normalize, if: :draft?\n"))
      red_rabbits = ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of).red_rabbits
      expected = [
        ["CallExpression", "nil"],
        ["SymbolLiteral", ":pym_was_here"],
        ["SymbolLiteral", "pym_was_here:"],
        ["SymbolLiteral", ":pym_was_here"],
      ]

      assert_equal(expected, red_rabbits.map { |each| [each.construct_name, each.replacement] })
    end
  end
end
