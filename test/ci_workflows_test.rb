# frozen_string_literal: true

require_relative "support/workflow_files"
require_relative "test_helper"

# How ci.yml and gates.yml share the jobs that test the project, which
# Cutter's release job follows (see CutterReleaseJobTest).
class CiWorkflowsTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  GATES = "./.github/workflows/gates.yml"
  private_constant(:GATES)

  def test_a_run_of_ci_has_cutters_version_job_the_gates_and_then_cutters_release_job_after_them
    jobs = workflow("ci.yml")["jobs"]

    assert_equal(%w[version gates release], jobs.keys)
    assert_equal(GATES, jobs.dig("gates", "uses"))
    assert_equal(%w[version gates], jobs.dig("release", "needs"))
  end

  def test_the_gates_job_has_no_condition
    refute(workflow("ci.yml").dig("jobs", "gates").key?("if"))
  end

  def test_ci_runs_for_a_tag_too
    assert_equal(["v*"], workflow("ci.yml")[true].dig("push", "tags"))
  end

  def test_the_gates_are_a_reusable_workflow
    assert_equal(%w[app gate gems prism-floor projects-on-master], workflow("gates.yml")["jobs"].keys.sort)
    assert(workflow("gates.yml")[true].key?("workflow_call"))
  end

  # ci.yml calls every job of gates.yml, and Cutter's release job counts a
  # skipped job as one that didn't pass, so a skipped gate would stop a
  # release.
  def test_no_job_of_the_gates_has_a_condition
    jobs = workflow("gates.yml")["jobs"]

    assert_empty(jobs.filter_map { |name, job| name if job.key?("if") })
  end

  # The gate and the tests with the projects on Ruby's master run on the
  # Rubies that mise.toml pins, as a contributor's do.
  def test_the_jobs_that_run_the_tests_take_their_rubies_from_mise
    setups = testing_jobs.transform_values { |job| job["steps"].filter_map { |step| step["uses"]&.split("@")&.first } }

    assert_equal(testing_jobs.transform_values { %w[actions/checkout jdx/mise-action] }, setups)
    refute(workflow("gates.yml")["env"].key?("MISE_DISABLE_TOOLS"))
  end

  def test_the_jobs_that_run_the_tests_run_on_each_system
    systems = testing_jobs.transform_values { |job| job.dig("strategy", "matrix", "os") }

    assert_equal(testing_jobs.transform_values { %w[ubuntu-latest macos-latest windows-latest] }, systems)
  end

  # The command that a contributor runs for the tests with the projects on
  # Ruby's master, which mise.toml declares.
  def test_the_job_of_the_projects_on_ruby_master_runs_the_contributors_command
    runs = workflow("gates.yml").dig("jobs", "projects-on-master", "steps").filter_map { |step| step["run"] }

    assert_equal(["mise run test:projects-on-master"], runs)
  end

  def test_the_gates_job_keeps_the_runs_read_only_permissions
    refute_includes(workflow("ci.yml").dig("jobs", "gates").keys, "permissions")
  end

  private def testing_jobs
    workflow("gates.yml")["jobs"].slice("gate", "projects-on-master")
  end
end
