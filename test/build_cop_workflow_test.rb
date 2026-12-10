# frozen_string_literal: true

require_relative "support/workflow_expression"
require_relative "support/workflow_files"

# build-cop.yml calls Cutter's build cop, which judges the runs of ci.yml alone,
# and none of fast.yml's. It reverts nothing until the repository variable
# BUILD_COP_REVERT is true. Its job names the release
# environment, which holds the release App's key, so it can revert and bisect
# commits that change workflow files.
class BuildCopWorkflowTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  CUTTER = "setdef/Cutter/.github/workflows/build-cop.yml@"
  private_constant(:CUTTER)

  def test_it_calls_cutters_build_cop_at_the_commit_the_release_job_calls
    release = workflow("ci.yml").dig("jobs", "release", "uses")[/@(\h{40})\z/, 1]

    assert_equal("#{CUTTER}#{release}", cop_job["uses"])
  end

  # GitHub's documentation says that a workflow_run that names several
  # workflows runs when any one of them completes.
  def test_it_runs_when_a_run_of_ci_ends_on_trunk
    trigger = workflow("build-cop.yml")[true]["workflow_run"]

    assert_equal(
      [[workflow("ci.yml")["name"]], ["completed"], ["trunk"]],
      trigger.values_at("workflows", "types", "branches")
    )
  end

  # The schedule learns the end of a run that the cop started, which sends no
  # workflow_run, and the watch starts the workflow by dispatch.
  def test_it_runs_on_a_schedule_and_on_a_dispatch
    trigger = workflow("build-cop.yml")[true]

    refute_empty(trigger["schedule"])
    assert(trigger.key?("workflow_dispatch"))
  end

  # A run of fast.yml on trunk may cover several pushes, and a newer push may
  # replace a run that waits, so no run of it is a verdict on one commit.
  def test_it_guards_trunk_and_follows_no_per_push_workflow
    assert_equal(["trunk", nil], cop_job["with"].values_at("branches", "per-push-workflow"))
  end

  def test_it_reverts_only_once_build_cop_revert_is_true
    reverts = [nil, "", "false", "yes", "true", "TRUE"].map do |value|
      WorkflowExpression.evaluate(expression(cop_job.dig("with", "revert")), { vars: { BUILD_COP_REVERT: value } })
    end

    assert_equal([false, false, false, false, true, true], reverts)
  end

  def test_its_watch_starts_it_again_when_a_run_it_started_ends
    assert(cop_job.dig("with", "watch"))
  end

  # The key is a secret of the release environment alone.
  def test_it_gets_the_release_app
    assert_equal(
      [
        { "app-id": "${{ vars.RELEASE_APP_ID }}", "app-environment": "release" },
        { "app-private-key": "${{ secrets.RELEASE_APP_PRIVATE_KEY }}" },
      ],
      [cop_job["with"].slice("app-id", "app-environment"), cop_job["secrets"]]
        .map { |values| values.transform_keys(&:to_sym) }
    )
  end

  # Cutter pushes reverts and bisect branches, runs jobs again and starts
  # workflows, and files issues, once reverting is on.
  def test_its_job_has_the_permissions_cutter_needs_and_the_workflow_has_none
    assert_empty(workflow("build-cop.yml")["permissions"])
    assert_equal([%w[actions write], %w[contents write], %w[issues write]], cop_job["permissions"].sort)
  end

  # Cutter starts each trial on a bisect branch with a dispatch, so a push of
  # the branch starts no second run.
  def test_ci_runs_on_a_dispatch_and_not_on_a_push_to_a_bisect_branch
    trigger = workflow("ci.yml")[true]

    assert_equal(["trunk"], trigger.dig("push", "branches"))
    assert(trigger.key?("workflow_dispatch"))
  end

  # A person can start the gate by hand on trunk.
  def test_fast_runs_on_a_dispatch
    assert(workflow("fast.yml")[true].key?("workflow_dispatch"))
  end

  def test_fast_puts_every_push_to_trunk_in_one_group_and_every_push_to_a_branch_in_the_branchs
    groups = [
      ["refs/heads/trunk", "a"],
      ["refs/heads/trunk", "b"],
      ["refs/heads/topic", "a"],
      ["refs/heads/topic", "b"],
    ].map { |ref, sha| fast_value("group", ref, sha) }

    assert_equal(%w[Fast-refs/heads/trunk Fast-refs/heads/trunk Fast-refs/heads/topic Fast-refs/heads/topic], groups)
  end

  # A rerun and a run started by hand join a group anew, and in the shared
  # group the next push would replace them while they waited.
  def test_fast_gives_a_dispatch_and_a_rerun_on_trunk_a_group_named_for_the_commit
    groups = [%w[push 1 a], %w[workflow_dispatch 1 a], %w[workflow_dispatch 1 b], %w[push 2 a]]
      .map { |event, attempt, sha| fast_value("group", "refs/heads/trunk", sha, event:, attempt:) }

    shared = "Fast-refs/heads/trunk"

    assert_equal([shared, "#{shared}-a", "#{shared}-b", "#{shared}-a"], groups)
  end

  def test_fast_cancels_no_run_on_trunk_and_the_older_run_of_a_branch
    cancels = %w[refs/heads/trunk refs/heads/topic].map { |ref| fast_value("cancel-in-progress", ref, "a") }

    assert_equal(%w[false true], cancels)
  end

  private def cop_job
    workflow("build-cop.yml").dig("jobs", "build-cop")
  end

  private def expression(value)
    value[/\A\$\{\{(.*)\}\}\z/m, 1]
  end

  private def fast_value(key, ref, sha, event: "push", attempt: "1")
    context = {
      github: { workflow: workflow("fast.yml")["name"], ref:, sha:, event_name: event, run_attempt: attempt },
    }
    WorkflowExpression.render(workflow("fast.yml").dig("concurrency", key), context)
  end
end
