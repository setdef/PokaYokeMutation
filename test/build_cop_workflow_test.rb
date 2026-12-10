# frozen_string_literal: true

require_relative "support/workflow_expression"
require_relative "support/workflow_files"

# build-cop.yml calls Cutter's build cop, which judges the runs of ci.yml
# alone. It reverts nothing until the repository variable BUILD_COP_REVERT is
# true. Its job names the release environment, which holds the release App's
# key, so it can revert and bisect commits that change workflow files.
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

  # GitHub sends no workflow_run event when a run of ci.yml that the cop started
  # ends, so the cop learns that it ended in a run that the schedule starts, or
  # in one that Cutter's watch job starts with workflow_dispatch.
  def test_it_runs_on_a_schedule_and_on_a_dispatch
    trigger = workflow("build-cop.yml")[true]

    refute_empty(trigger["schedule"])
    assert(trigger.key?("workflow_dispatch"))
  end

  # A run of ci.yml on trunk may cover several pushes, so the cop follows no
  # workflow that runs once for each push.
  def test_it_guards_trunk_and_follows_no_per_push_workflow
    assert_equal(["trunk", nil], cop_job["with"].values_at("branches", "per-push-workflow"))
  end

  def test_it_reverts_only_once_build_cop_revert_is_true
    reverts = [nil, "", "false", "yes", "true", "TRUE"].map do |value|
      WorkflowExpression.evaluate(expression(cop_job.dig("with", "revert")), { vars: { BUILD_COP_REVERT: value } })
    end

    assert_equal([false, false, false, false, true, true], reverts)
  end

  # With watch true, Cutter's watch job starts the cop again with
  # workflow_dispatch when a run of ci.yml that the cop started ends.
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

  private def cop_job
    workflow("build-cop.yml").dig("jobs", "build-cop")
  end

  private def expression(value)
    value[/\A\$\{\{(.*)\}\}\z/m, 1]
  end
end
