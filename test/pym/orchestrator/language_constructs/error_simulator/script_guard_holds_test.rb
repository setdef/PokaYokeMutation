# frozen_string_literal: true

require_relative("../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/script_guard"

module PokaYokeMutation
  class ScriptGuardHoldsTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    parallelize_me!

    def holds?(source)
      ErrorSimulator::ScriptGuard.holds?(Prism.parse(source).value.statements.body.first)
    end

    def test_a_node_holds_the_check_when_it_is_the_check
      assert_equal([true] * 2, ["__FILE__ == $0", "(($0 != __FILE__))"].map { |source| holds?(source) })
    end

    def test_a_node_holds_the_check_when_it_has_the_check_in_a_call_s_arguments_an_array_or_a_block
      sources = ["foo(__FILE__ == $0)", "[a, [$0 != __FILE__]]", "items.any? { __FILE__ == $0 }"]

      assert_equal([true] * 3, sources.map { |source| holds?(source) })
    end

    def test_a_node_holds_the_check_when_it_has_the_check_in_an_operand_of_an_operand
      assert(holds?("a && (b || __FILE__ == $0)"))
    end

    def test_a_node_holds_no_check_when_nothing_inside_it_is_the_check
      sources = ["foo(__FILE__ == name)", "[a, $0 == $PROGRAM_NAME]", "items.any? { __FILE__ }", "a"]

      assert_equal([false] * 4, sources.map { |source| holds?(source) })
    end
  end
end
