# frozen_string_literal: true

require_relative "support/workflow_expression"
require_relative "support/workflow_files"

# The expressions and values of build-cop.yml that GitHub reads, which decide
# what the build cop does with a run: whether it mints the token that pushes,
# whether the script is told to do nothing, how each token reaches the script,
# and what it checks out. A mistake in any of them makes the cop push when it
# should not, or never push, and no run of the script shows it, since the
# script reads only the values it is given.
class BuildCopWorkflowValuesTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  RUNS = {
    "a schedule": { github: { event_name: "schedule" } },
    "a run that ended": { github: { event_name: "workflow_run" } },
    "a run by hand that is a dry one": { github: { event_name: "workflow_dispatch" }, inputs: { "dry-run": true } },
    "a run by hand that is not": { github: { event_name: "workflow_dispatch" }, inputs: { "dry-run": false } },
  }.freeze
  private_constant(:RUNS)

  # The token is for pushes, and a dry run pushes nothing, so a run by hand
  # that is a dry one mints none.
  def test_the_token_is_minted_unless_a_run_by_hand_is_a_dry_run
    minted = RUNS.transform_values { |context| WorkflowExpression.evaluate(step("push-token")["if"], context) }

    assert_equal(RUNS.keys.zip([true, true, false, true]).to_h, minted)
  end

  # The script is told to do nothing only for a run by hand that asked for a
  # dry run, which is the one that has no token. GitHub gives a boolean as the
  # word the script reads: true or false.
  def test_the_script_is_told_to_do_nothing_only_for_a_run_by_hand_that_asked_for_a_dry_run
    told = RUNS.transform_values do |context|
      WorkflowExpression.render(last_step.dig("env", "BUILD_COP_DRY_RUN"), context)
    end

    assert_equal(RUNS.keys.zip(%w[false false true false]).to_h, told)
  end

  # A trial is a push of a bisect branch, and the cop judges the run of CI
  # that ends there as it judges a dispatched one. The run of Fast that the
  # same push starts, and the runs for pull requests, start nothing.
  def test_the_cop_runs_when_ci_ends_on_a_bisect_branch_by_push_or_dispatch
    branch = "bisect/#{'a' * 40}"
    judged = %w[push workflow_dispatch].map { |event| runs?(event:, name: "CI", branch:) }

    assert_equal([true, true], judged)
  end

  def test_the_cop_ignores_fast_on_a_bisect_branch_and_any_pull_request_run
    fast = runs?(event: "push", name: "Fast", branch: "bisect/x")
    pull_request = runs?(event: "pull_request", name: "CI", branch: "trunk")

    assert_equal([false, false], [fast, pull_request])
  end

  def test_a_run_by_hand_asks_for_a_dry_run_as_a_yes_or_no
    input = build_cop_workflow.dig(true, "workflow_dispatch", "inputs", "dry-run")

    assert_equal(%w[boolean], [input["type"]])
  end

  # The system shows every process's arguments to other users, and every
  # process the step starts gets its environment, so a token in an env entry
  # of the step is in every process's environment. A here-document is a file
  # that the shell reads, which no process lists.
  def test_the_script_is_given_the_runs_own_token_first_and_the_apps_second_on_standard_input
    script = [".github/scripts/build-cop.sh <<'TOKENS'", "${{ github.token }}"]

    assert_equal([*script, "${{ steps.push-token.outputs.token }}", "TOKENS"], last_step["run"].lines(chomp: true))
  end

  def test_no_step_has_a_token_in_its_environment
    environments = cop_job["steps"].filter_map { |step| step["env"] }

    assert_empty(environments.flat_map(&:to_a).select { |_name, value| value.to_s.match?(/token|secret/i) })
  end

  def test_it_checks_out_trunk_with_every_commit_for_the_revert
    with = cop_job["steps"].first["with"]

    assert_equal(["trunk", 0], with.values_at("ref", "fetch-depth"))
  end

  # The action keeps them unless it is told not to.
  def test_the_checkout_is_told_to_keep_no_credentials
    assert_same(false, cop_job["steps"].first.dig("with", "persist-credentials"))
  end

  def test_it_runs_every_half_hour
    assert_equal(["11,41 * * * *"], build_cop_workflow[true]["schedule"].map { |schedule| schedule["cron"] })
  end

  def test_its_steps_run_in_bash
    assert_equal("bash", build_cop_workflow.dig("defaults", "run", "shell"))
  end

  def test_it_runs_on_ubuntu_and_is_given_fifteen_minutes
    assert_equal(["ubuntu-24.04", 15], cop_job.values_at("runs-on", "timeout-minutes"))
  end

  # The job holds the App's key, so no action it runs moves under it.
  def test_every_action_it_runs_is_pinned_to_a_commit
    actions = cop_job["steps"].filter_map { |step| step["uses"] }

    assert_empty(actions.grep_v(%r{\A[\w.-]+/[\w.-]+@\h{40}\z}))
  end

  private def runs?(event:, name:, branch:)
    run = { event:, name:, head_branch: branch }
    WorkflowExpression.evaluate(cop_job["if"], { github: { event_name: "workflow_run", event: { workflow_run: run } } })
  end

  private def cop_job
    build_cop_workflow.dig("jobs", "cop")
  end

  private def last_step
    cop_job["steps"].last
  end

  private def step(id)
    cop_job["steps"].find { |step| step["id"] == id }
  end

  private def build_cop_workflow
    workflow("build-cop.yml")
  end
end
