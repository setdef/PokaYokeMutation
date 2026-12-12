# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator"
require "pym/orchestrator/language_constructs/error_simulator/walk"

module PokaYokeMutation
  # A red rabbit inside a condition that holds the script guard would run the file's
  # script code inside the poka-yokes' process, whichever language construct's errors make it.
  class WalkScriptGuardTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def red_rabbits(source, simulated_errors = ErrorSimulator::ALL)
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      walk = ErrorSimulator::Walk.new(parsed, simulated_errors:, policy: SilentPolicy.of)
      walk.red_rabbits.map do |red_rabbit|
        original = source.byteslice(red_rabbit.start_offset, red_rabbit.end_offset - red_rabbit.start_offset)
        [red_rabbit.construct_name, original, red_rabbit.replacement]
      end
    end

    def test_a_block_in_a_condition_that_holds_the_script_guard_is_not_emptied
      assert_equal([%w[BlockStatement main nil]], red_rabbits("main unless foo { __FILE__ == $0 }"))
    end

    def test_an_array_in_a_condition_that_holds_the_script_guard_is_not_emptied_and_its_method_is_not_swapped
      assert_equal([%w[BlockStatement main nil]], red_rabbits("main unless [__FILE__ == $0].any?"))
    end

    def test_a_boolean_in_a_condition_that_holds_the_script_guard_is_not_flipped
      assert_equal([%w[BlockStatement main nil]], red_rabbits("main unless (__FILE__ == $0 ? true : false)"))
    end

    def test_a_number_in_a_condition_that_holds_the_script_guard_is_not_changed
      assert_equal([%w[BlockStatement main nil]], red_rabbits("main if __FILE__ == $0 && ARGV.size > 1"))
    end

    def test_a_number_in_the_body_of_a_condition_that_holds_the_script_guard_is_changed
      expected = [["BlockStatement", "main(2)", "nil"], %w[NumberLiteral 2 0]]

      assert_equal(expected, red_rabbits("main(2) if __FILE__ == $0"))
    end

    def test_the_body_of_a_condition_that_holds_the_script_guard_keeps_its_red_rabbits
      expected = [["ArithmeticOperator", "a + b", "a - b"], ["BlockStatement", "main(a + b)", "nil"]]

      assert_equal(expected, red_rabbits("main(a + b) if __FILE__ == $0"))
    end

    def test_the_branches_of_a_ternary_whose_condition_holds_the_script_guard_keep_their_red_rabbits
      expected = [
        %w[BlockStatement true nil],
        %w[BlockStatement false nil],
        %w[BooleanLiteral true false],
        %w[BooleanLiteral false true],
      ]

      assert_equal(expected, red_rabbits("__FILE__ == $0 ? true : false"))
    end

    def test_an_operand_that_holds_no_script_guard_keeps_its_red_rabbits
      expected = [
        ["ConditionalExpression", "ready == 1", "true"],
        ["EqualityOperator", "ready == 1", "ready != 1"],
        %w[NumberLiteral 1 0],
      ]

      assert_equal(expected, red_rabbits("__FILE__ == $0 && ready == 1"))
    end

    def test_a_condition_that_holds_the_script_guard_in_an_elsif_leaves_the_branches_their_red_rabbits
      source = "if a\n  x(1 + 1)\nelsif foo { __FILE__ == $0 }\n  y(2 + 2)\nend\n"

      assert_equal(
        [["ArithmeticOperator", "1 + 1", "1 - 1"], ["ArithmeticOperator", "2 + 2", "2 - 2"]],
        red_rabbits(source, [ErrorSimulator::Constructs::ArithmeticOperator])
      )
    end

    def test_a_guard_clause_of_an_in_pattern_that_holds_the_script_guard_gets_no_red_rabbit
      source = "case x\nin Integer if foo(a < b, __FILE__ == $0)\n  y\nend\n"

      assert_empty(red_rabbits(source, [ErrorSimulator::Constructs::EqualityOperator]))
    end

    # One source for each language construct, and the same source with a comparison that
    # isn't the script guard, which proves the source makes red rabbits of its own.
    INSIDE = {
      ArithmeticOperator: "a + b",
      ArrayDeclaration: "[1]",
      AssignmentOperator: "(x += 1)",
      BlockStatement: "bar { a\n b }",
      BooleanLiteral: "true",
      CallExpression: "bar { run }",
      ConditionalExpression: "a < b",
      EqualityOperator: "a < b",
      LogicalOperator: "a && b",
      MethodExpression: "items.sort",
      ObjectLiteral: "{ a: 1 }",
      OptionalChaining: "a&.b",
      RangeOperator: "1..2",
      Regex: "/a+/",
      StringLiteral: "\"x\"",
      UnaryOperator: "-a",
    }.freeze
    private_constant(:INSIDE)

    INSIDE.each do |name, inside|
      define_method(:"test_#{name}_makes_no_mutant_inside_a_condition_that_holds_the_script_guard") do
        assert_empty(red_rabbits_inside(name, "foo(#{inside}, __FILE__ == $0)"))
      end

      define_method(:"test_#{name}_makes_a_mutant_inside_a_condition_that_holds_no_script_guard") do
        refute_empty(red_rabbits_inside(name, "foo(#{inside}, __FILE__ == other)"))
      end
    end

    private def red_rabbits_inside(name, condition)
      source = "main unless #{condition}"
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      simulated_errors = [ErrorSimulator::Constructs.const_get(name)]
      walk = ErrorSimulator::Walk.new(parsed, simulated_errors:, policy: SilentPolicy.of)
      walk.red_rabbits.select { |red_rabbit| red_rabbit.start_offset >= source.index(condition) }
    end
  end
end
