# frozen_string_literal: true

require_relative "support/workflow_expression"

# The expressions of GitHub's workflows that the tests of the workflows rely on
# this class to evaluate as GitHub does.
class WorkflowExpressionTest < Minitest::Test
  parallelize_me!

  CONTEXT = { github: { ref: "refs/heads/Trunk", sha: "abc" }, inputs: { "dry-run": true } }.freeze
  private_constant(:CONTEXT)

  def evaluate(text)
    WorkflowExpression.evaluate(text, CONTEXT)
  end

  def test_a_context_is_read_by_its_path_and_is_null_where_it_has_no_value
    assert_equal(
      ["refs/heads/Trunk", true, nil],
      [evaluate("github.ref"), evaluate("inputs.dry-run"), evaluate("github.missing")]
    )
  end

  def test_strings_are_compared_without_regard_to_case
    assert_equal(
      [true, false],
      [evaluate("github.ref == 'REFS/heads/trunk'"), evaluate("github.ref != 'refs/heads/trunk'")]
    )
  end

  def test_and_and_or_give_one_of_their_operands
    assert_equal(["x", "", "y"], [evaluate("true && 'x'"), evaluate("'' && 'x'"), evaluate("null || 'y'")])
  end

  def test_the_right_operand_is_read_even_when_the_left_decides
    assert_equal([true, false], [evaluate("true || (false && true)"), evaluate("false && (true || false)")])
  end

  def test_not_binds_tighter_than_comparison_and_parentheses_group
    assert_equal([false, true], [evaluate("!true == true"), evaluate("!(true == false)")])
  end

  def test_a_whole_number_is_a_number_that_is_false_only_as_zero
    assert_equal([75, 30, "ok"], [evaluate("75"), evaluate("0 || 30"), evaluate("1 && 'ok'")])
  end

  def test_format_fills_each_placeholder
    assert_equal("-abc and abc", evaluate("format('-{0} and {0}', github.sha)"))
  end

  def test_starts_with_compares_without_regard_to_case
    assert_equal(
      [true, false],
      [evaluate("startsWith(github.ref, 'REFS/heads/')"), evaluate("startsWith(github.ref, 'refs/tags/')")]
    )
  end

  def test_cancelled_says_whether_someone_canceled_the_run
    assert_equal(
      [false, true],
      [evaluate("cancelled()"), WorkflowExpression.evaluate("cancelled()", { cancelled: true })]
    )
  end

  def test_a_value_has_each_expression_in_it_evaluated_and_shown
    text = "${{ github.sha }}-${{ inputs.dry-run }}${{ github.missing }}${{\n github.ref == 'x' || 'else' }}"

    assert_equal("abc-trueelse", WorkflowExpression.render(text, CONTEXT))
  end

  def test_text_that_it_has_no_rule_for_is_refused
    assert_raises(WorkflowExpression::Unsupported) { evaluate("contains(github.ref, 'x')") }
  end
end
