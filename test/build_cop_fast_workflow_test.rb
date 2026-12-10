# frozen_string_literal: true

require_relative "support/workflow_expression"
require_relative "support/workflow_files"

# How build-cop.yml follows fast.yml: it runs when a run of Fast ends on trunk,
# as it does when a run of CI ends, and not when one ends on a branch it
# bisects on, where each push of the cop's runs Fast and the cop has nothing
# to learn. The cop's judgment of a red Fast run rests on fast.yml giving each
# push to trunk a run of its own that nothing cancels.
class BuildCopFastWorkflowTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  # GitHub's documentation says that a workflow_run that names several
  # workflows runs when any one of them completes.
  def test_it_follows_fast_as_well_as_ci
    trigger = workflow("build-cop.yml")[true]["workflow_run"]

    assert_equal(%w[ci.yml fast.yml].map { |name| workflow(name)["name"] }, trigger["workflows"])
  end

  def test_a_run_of_fast_on_a_bisect_branch_or_for_a_pull_request_starts_nothing
    runs = {
      "Fast on trunk": ["push", fast, "trunk"],
      "CI on trunk": ["push", ci, "trunk"],
      "CI on a branch": ["push", ci, "bisect-1"],
      "Fast on a bisect branch": ["push", fast, "bisect-1"],
      "Fast for a pull request": ["pull_request", fast, "feature"],
      "CI for a pull request": ["pull_request", ci, "feature"],
    }
    started = runs.transform_values { |event, name, branch| cop_starts?(workflow_run(event, name, branch)) }

    assert_equal(runs.keys.zip([true, true, true, false, false, false]).to_h, started)
  end

  def test_the_cop_starts_on_a_schedule_and_on_a_dispatch
    assert_equal(
      [true, true],
      %w[schedule workflow_dispatch].map do |event|
        cop_starts?(github: { event_name: event })
      end
    )
  end

  def test_fast_gives_each_push_to_trunk_a_run_of_its_own_and_each_push_to_a_branch_the_branchs
    groups = [
      ["refs/heads/trunk", "a"],
      ["refs/heads/trunk", "b"],
      ["refs/heads/topic", "a"],
      ["refs/heads/topic", "b"],
]
      .map do |ref, sha|
      fast_value("group", ref, sha)
    end

    assert_equal([3, groups[2]], [groups.uniq.size, groups[3]])
  end

  def test_fast_cancels_no_run_on_trunk_and_the_older_run_of_a_branch
    cancels = %w[refs/heads/trunk refs/heads/topic].map { |ref| fast_value("cancel-in-progress", ref, "a") }

    assert_equal(%w[false true], cancels)
  end

  private def fast
    workflow("fast.yml")["name"]
  end

  private def ci
    workflow("ci.yml")["name"]
  end

  private def workflow_run(event, name, head_branch)
    {
      github: {
        event_name: "workflow_run",
        event: { workflow_run: { event:, name:, head_branch: } },
      },
    }
  end

  private def cop_starts?(context)
    WorkflowExpression.evaluate(workflow("build-cop.yml").dig("jobs", "cop", "if"), context)
  end

  private def fast_value(key, ref, sha)
    context = { github: { workflow: fast, ref:, sha: } }
    WorkflowExpression.render(workflow("fast.yml").dig("concurrency", key), context)
  end
end
