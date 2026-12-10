# frozen_string_literal: true

require_relative "support/workflow_files"
require_relative "support/workflow_runs"
require_relative "test_helper"

# What the project's CI may ask of GitHub's runners: a job on a macOS, Windows,
# or ARM runner only builds and packs the orchestrator's app, which no other
# job waits for (see ReleaseGemsWorkflowTest), except for one job on Windows
# that has a time limit of 5 minutes.
class CiRunnersTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  BUILD_ACTIONS = %w[actions/checkout jdx/mise-action actions/upload-artifact].freeze
  # The scripts that build and pack an app, which a step may start.
  BUILD_SCRIPTS = /\b(?:build|gem)\.rb\b|alpine\.sh unchecked\z/
  # The scripts that run the packed gem, which no step on those runners may
  # start.
  CHECK_SCRIPTS = /check\.rb|alpine\.sh\z/
  WINDOWS_MINUTES = 5
  private_constant(:BUILD_ACTIONS, :BUILD_SCRIPTS, :CHECK_SCRIPTS, :WINDOWS_MINUTES)

  def test_a_job_on_a_macos_runner_only_builds_and_packs_an_app
    assert_empty(named(jobs_on(/macos/i).reject { |run| builds?(run) }))
  end

  def test_a_job_on_an_arm_runner_only_builds_and_packs_an_app
    assert_empty(named(jobs_on(/arm/i).reject { |run| builds?(run) }))
  end

  def test_a_push_to_trunk_starts_at_most_one_windows_job_that_builds_no_app
    assert_operator(named(jobs_on(/windows/i, pushes_to_trunk).reject { |run| builds?(run) }).size, :<=, 1)
  end

  def test_a_windows_job_that_builds_no_app_has_a_time_limit_of_5_minutes_or_less
    slow = jobs_on(/windows/i, pushes_to_trunk).reject { |run| builds?(run) || run.minutes&.<=(WINDOWS_MINUTES) }

    assert_empty(named(slow))
  end

  # Only the x86_64 Linux platforms run the packed gem, so every other
  # platform's job stops at building and packing it.
  def test_the_gem_is_checked_for_the_two_x86_64_linux_platforms_and_no_other
    checked = runs_of("gates.yml").select { |run| run.job == "app" && run.steps.any? { |step| checks?(step) } }
    platforms = checked.map { |run| run.matrix["platform"] }

    assert_equal(%w[x86_64-linux x86_64-linux-musl], platforms.sort)
  end

  # A failure anywhere else in the run stops the app job before it takes one
  # of the runners that few jobs can hold, and its first failure cancels the
  # builds that are waiting or running.
  def test_the_app_job_needs_every_job_that_does_not_need_it
    dependents = gates_jobs.select { |_, job| Array(job["needs"]).include?("app") }
    others = gates_jobs.keys - ["app"] - dependents.keys

    assert_equal(others.sort, gates_jobs.dig("app", "needs").sort)
  end

  def test_the_app_job_stops_at_the_first_failure
    assert(gates_jobs.dig("app", "strategy", "fail-fast"))
  end

  private def gates_jobs
    workflow("gates.yml")["jobs"]
  end

  private def workflow_names
    Dir.children(File.dirname(workflow_path("ci.yml"))).grep(/\.ya?ml\z/).sort
  end

  # The workflows that a push to trunk starts: a push with no filter, or one
  # whose branches match trunk. A push with only tags starts none.
  private def pushes_to_trunk
    workflow_names.select do |name|
      push = workflow(name)[true]["push"]
      push.is_a?(Hash) && (push["branches"] || (push["tags"] ? [] : ["**"])).any? { |glob| File.fnmatch(glob, "trunk") }
    end
  end

  private def jobs_on(runner, names = workflow_names)
    runs = names.flat_map { |name| runs_of(name) }
    runs.select { |run| run.runner.match?(runner) }
  end

  private def runs_of(name)
    WorkflowRuns.new(workflow_names.to_h { |each| [each, workflow(each)] }).of(name)
  end

  private def checks?(step)
    step["run"].to_s.match?(CHECK_SCRIPTS)
  end

  private def named(runs)
    runs.map { |run| "#{run.job} on #{run.runner}" }
  end

  private def builds?(run)
    run.steps.all? { |step| building?(step) }
  end

  private def building?(step)
    return BUILD_ACTIONS.include?(step["uses"].split("@").first) if step["uses"]

    !checks?(step) && (step["run"].match?(BUILD_SCRIPTS) || step.dig("env", "VERSION"))
  end
end
