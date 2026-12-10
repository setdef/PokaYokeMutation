# frozen_string_literal: true

require_relative("../../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../../support/conditional_expression_case")

# Which conditions and operands the errors of the conditional expression leave
# alone because they hold the script guard.
class ConditionalExpressionScriptGuardTest < Minitest::Test
  parallelize_me!

  include ConditionalExpressionCase

  def test_makes_no_red_rabbit_of_the_script_guard
    assert_empty(edits("main if __FILE__ == $0"))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_written_with_the_program_name
    assert_empty(edits("main if __FILE__ == $PROGRAM_NAME"))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_written_the_other_way_round
    assert_empty(edits("main if $0 == __FILE__"))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_in_parentheses
    assert_empty(edits("main if (__FILE__ == $0)"))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_as_the_condition_of_an_unless_a_loop_or_a_ternary
    source = [
      "main unless __FILE__ == $0",
      "main while __FILE__ == $0",
      "main until __FILE__ == $0",
      "__FILE__ == $0 ? a : b",
]

    assert_empty(edits(source.join("\n")))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_as_a_value
    assert_empty(edits("script = __FILE__ == $0\nf(__FILE__ == $0)\n"))
  end

  def test_makes_no_red_rabbit_of_an_operator_that_has_the_script_guard_as_an_operand
    source = ["__FILE__ == $0 && main", "__FILE__ == $0 || main", "__FILE__ == $0 and main", "(__FILE__ == $0) or main"]

    assert_empty(edits(source.join("\n")))
  end

  def test_makes_no_red_rabbit_of_an_operator_with_the_script_guard_as_an_operand_that_is_a_condition
    assert_empty(edits("main if __FILE__ == $0 && ready\n"))
  end

  def test_makes_no_red_rabbit_of_a_negation_of_the_script_guard_that_is_a_condition
    assert_empty(edits("main if !(__FILE__ == $0)\nmain unless !(__FILE__ == $0)\nmain if (not __FILE__ == $0)\n"))
  end

  def test_makes_no_red_rabbit_of_the_script_guard_written_as_not_equal
    assert_empty(edits("main unless __FILE__ != $0\nreturn if $PROGRAM_NAME != __FILE__\n"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_holds_the_script_guard_in_an_operand_of_an_operand
    assert_empty(edits("main if x || (a && __FILE__ == $0)"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_holds_the_script_guard_deep_inside_it
    assert_empty(edits("main unless x && !(y || (a && $0 == __FILE__))"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_holds_the_script_guard_in_a_call_s_arguments
    assert_empty(edits("exit if foo(__FILE__ == $0)"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_holds_the_script_guard_in_an_array
    assert_empty(edits("main unless [__FILE__ == $0, other].any?"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_holds_the_script_guard_in_a_block
    assert_empty(edits("main while items.any? { |item| item && __FILE__ == $0 }"))
  end

  def test_makes_no_red_rabbit_of_a_comparison_that_holds_the_script_guard_in_a_call_s_arguments
    assert_empty(edits("ready = foo(__FILE__ == $0) == 1"))
  end

  def test_makes_a_red_rabbit_of_a_condition_and_a_comparison_that_hold_no_script_guard_in_a_call_s_arguments
    assert_equal(%w[true false true false], replacements("exit if foo(__FILE__ == name)"))
  end

  def test_makes_a_red_rabbit_of_an_operand_that_is_not_the_script_guard
    assert_equal(["__FILE__ == $0 && true"], changed("__FILE__ == $0 && ready == 1"))
  end

  def test_makes_a_red_rabbit_of_the_body_of_a_script_guard
    assert_equal(
      ["if __FILE__ == $0\n  true\nend", "if __FILE__ == $0\n  false\nend"],
      changed("if __FILE__ == $0\n  a == b\nend")
    )
  end

  def test_makes_a_red_rabbit_of_a_comparison_of_other_values_with_the_names_of_the_guard
    assert_equal(%w[true false], replacements("x = a == $0"))
  end
end
