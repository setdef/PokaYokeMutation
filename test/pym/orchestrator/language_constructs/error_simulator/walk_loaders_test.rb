# frozen_string_literal: true

require_relative("../../../../support/silent_policy")
require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/walk"

module PokaYokeMutation
  class WalkLoadersTest < Minitest::Test
    parallelize_me!

    def red_rabbits(source)
      parsed = Orchestrator::LanguageConstructs::ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      walk = Orchestrator::LanguageConstructs::ErrorSimulator::Walk.new(parsed, policy: SilentPolicy.of)
      walk.red_rabbits.map do |red_rabbit|
        from = red_rabbit.start_offset
        to = red_rabbit.end_offset
        [red_rabbit.construct_name, source.byteslice(from...to), red_rabbit.replacement]
      end
    end

    def test_an_autoload_with_a_condition_is_not_removed
      expected = [
        ["ConditionalExpression", "a < b", "true"],
        ["ConditionalExpression", "a < b", "false"],
        ["EqualityOperator", "a < b", "a <= b"],
        ["EqualityOperator", "a < b", "a >= b"],
      ]

      assert_equal(expected, red_rabbits("autoload :X, \"x\" if a < b"))
    end

    def test_a_require_that_is_the_whole_body_of_a_method_is_not_removed
      assert_empty(red_rabbits("def load_json = require(\"json\")\n"))
    end

    def test_a_run_of_loaders_that_is_the_whole_body_of_a_branch_is_not_removed
      expected = [%w[ConditionalExpression a true], %w[ConditionalExpression a false]]

      assert_equal(expected, red_rabbits("if a\n  require \"json\"\n  load \"x.rb\"\nend\n"))
    end

    def test_an_autoload_on_a_module_is_not_removed
      assert_empty(red_rabbits("def f = Billing.autoload(:Json, \"json\")\n"))
    end

    def test_a_require_that_is_the_condition_of_an_if_gets_no_red_rabbit
      assert_equal([%w[BlockStatement a nil]], red_rabbits("if require(\"json\")\n  a\nend\n"))
    end

    def test_the_receiver_of_an_autoload_on_a_module_still_gets_red_rabbits
      assert_equal([["MethodExpression", "path.sort", "path"]], red_rabbits("path.sort.autoload(:Json, \"json\")"))
    end

    def test_a_method_that_holds_a_loader_and_other_statements_still_gets_its_red_rabbits
      assert_equal(
        [["BlockStatement", "require \"json\"\n  puts total", "nil"], ["CallExpression", "puts total", "nil"]],
        red_rabbits("def f\n  require \"json\"\n  puts total\nend\n")
      )
    end
  end
end
