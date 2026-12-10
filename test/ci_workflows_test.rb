# frozen_string_literal: true

require_relative "support/workflow_files"
require_relative "test_helper"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/build_cop"

# How ci.yml and gates.yml share the jobs that test the project, and how
# Cutter's release job follows them. The build cop reads the runs of ci.yml and
# counts a run on trunk green only when every one of its jobs succeeded, a
# skipped job included, so every job runs on trunk, where Cutter publishes
# nothing: it says what trunk would release as, and records a published release
# that trunk's changelog lacks. On the bisect branches that the build cop's
# trials run on, Cutter's job passes with a notice. On a tag run Cutter releases, and
# checks that every other job of that run passed.
class CiWorkflowsTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  GATES = "./.github/workflows/gates.yml"
  CUTTER = "setdef/Cutter/.github/workflows/release.yml@"
  private_constant(:GATES, :CUTTER)

  def test_a_run_of_ci_has_the_gates_and_then_cutters_release_job_after_them
    jobs = workflow("ci.yml")["jobs"]

    assert_equal(%w[gates release], jobs.keys)
    assert_equal(GATES, jobs.dig("gates", "uses"))
    assert_equal(["gates"], jobs.dig("release", "needs"))
  end

  def test_the_release_job_calls_cutters_release_workflow_pinned_by_commit
    jobs = workflow("ci.yml")["jobs"]

    assert_match(/\A#{Regexp.escape(CUTTER)}\h{40}\z/o, jobs.dig("release", "uses"))
  end

  # The comment gives the release's version, which a SHA doesn't show.
  def test_cutter_is_pinned_by_commit_with_its_release_in_a_comment
    assert_match(/uses: #{Regexp.escape(CUTTER)}\h{40} # v\d+\.\d+\.\d+$/o, File.read(workflow_path("ci.yml")))
  end

  # A skipped job is not green to the build cop, so no job of a run on trunk
  # has a condition that skips it there.
  def test_no_job_of_ci_has_a_condition
    jobs = workflow("ci.yml")["jobs"]

    assert_empty(jobs.filter_map { |name, job| name if job.key?("if") })
  end

  # The build cop's trial of a commit is a push of its bisect branch, which
  # the App's token makes, so that the end of the run reaches the cop.
  def test_ci_runs_on_trunk_and_on_the_bisect_branches_and_for_a_tag_and_on_a_dispatch
    trigger = workflow("ci.yml")[true]

    assert_equal(["trunk", "#{BuildCop::BISECT}**"], trigger.dig("push", "branches"))
    assert_equal(["v*"], trigger.dig("push", "tags"))
    assert(trigger.key?("workflow_dispatch"))
  end

  # Cutter starts the workflow of the release job on trunk after it records a
  # release there, and the old workflow of the tag run is gone.
  def test_a_tag_is_released_by_the_run_of_ci_and_no_other_workflow_holds_cutters_job
    files = Dir.glob(workflow_path("*.yml"))
    holders = files.filter_map { |file| File.basename(file) if File.read(file).include?(CUTTER) }

    assert_equal(["ci.yml"], holders)
  end

  def test_the_gates_are_a_reusable_workflow
    assert_equal(%w[app gate gems prism-floor projects-on-master], workflow("gates.yml")["jobs"].keys.sort)
    assert(workflow("gates.yml")[true].key?("workflow_call"))
  end

  # ci.yml calls every job of gates.yml, so a job skipped on trunk would leave
  # the build cop a run that isn't green.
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

  def test_the_release_job_has_the_permissions_cutter_needs_and_the_run_has_no_more
    ci = workflow("ci.yml")

    permissions = ci.dig("jobs", "release", "permissions")

    assert_equal([%w[actions write], %w[contents write], %w[issues write]], permissions.sort)
    assert_equal([%w[contents read]], ci["permissions"].to_a)
  end

  def test_only_a_pushed_tag_releases
    inputs = workflow("ci.yml").dig("jobs", "release", "with")

    assert_equal([false], inputs.values_at("release-without-tag"))
  end

  def test_the_gates_job_keeps_the_runs_read_only_permissions
    refute_includes(workflow("ci.yml").dig("jobs", "gates").keys, "permissions")
  end

  private def testing_jobs
    workflow("gates.yml")["jobs"].slice("gate", "projects-on-master")
  end
end
