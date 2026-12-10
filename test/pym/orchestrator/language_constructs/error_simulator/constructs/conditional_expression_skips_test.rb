# frozen_string_literal: true

require_relative("../../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../../support/conditional_expression_case")

class ConditionalExpressionSkipsTest < Minitest::Test
  parallelize_me!

  include ConditionalExpressionCase

  def test_makes_no_red_rabbit_of_a_condition_that_is_true_or_false
    assert_empty(edits("if true then x end\nunless false then x end\nwhile false do x end\nuntil true do x end\n"))
  end

  def test_makes_no_red_rabbit_of_a_condition_that_is_true_or_false_in_parentheses
    assert_empty(edits("if (true) then x end\nx = (false)\n"))
  end

  def test_makes_no_red_rabbit_of_true_or_false_as_a_value
    assert_empty(edits("x = true\ny = false\n"))
  end

  def test_makes_a_red_rabbit_of_a_condition_that_holds_true_and_none_of_the_true
    assert_equal(["if true then x end", "if false then x end"], changed("if !true then x end"))
  end

  def test_makes_no_red_rabbit_of_a_comparison_that_is_not_one_of_the_six_operators
    assert_empty(edits("a <=> b\na === b\na =~ b\na !~ b\na.eql?(b)\na.==(b)\na.equal?(b)\n"))
  end

  def test_makes_no_red_rabbit_of_a_value_that_is_not_a_comparison_or_a_logical_operator
    assert_empty(edits("x = a\ny = !a\nz = a.b\nw = a & b\n"))
  end

  def test_makes_a_red_rabbit_of_an_expression_condition_that_is_not_a_comparison
    assert_equal(%w[true false], replacements("if a <=> b then x end"))
  end
end
