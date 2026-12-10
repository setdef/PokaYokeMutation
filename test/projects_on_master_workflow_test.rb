# frozen_string_literal: true

require_relative "support/workflow_files"
require_relative "test_helper"

# projects-on-master.yml runs the tests with the projects on Ruby's master once
# a day, on Linux, in a workflow of its own, so that a failure of it is a
# failed scheduled run, which no run of ci.yml waits for.
class ProjectsOnMasterWorkflowTest < Minitest::Test
  parallelize_me!

  include WorkflowFiles

  def test_it_runs_every_day_and_when_a_person_starts_it
    trigger = workflow("projects-on-master.yml")[true]
    days = trigger["schedule"].map { |entry| entry["cron"].split.drop(2) }

    assert_equal(%w[schedule workflow_dispatch], trigger.keys.sort)
    assert_equal([%w[* * *]], days)
  end

  # A push, or a call from another workflow, would make a failure of it part
  # of a run of CI, which the build cop judges.
  def test_no_push_and_no_other_workflow_starts_it
    calls = %w[ci.yml gates.yml].flat_map { |name| workflow(name)["jobs"].values.filter_map { |job| job["uses"] } }

    assert_empty(calls.grep(/projects-on-master/))
    assert_empty(workflow("projects-on-master.yml")[true].keys & %w[push pull_request workflow_call])
  end

  # The command that a contributor runs for the tests with the projects on
  # Ruby's master, which mise.toml declares.
  def test_its_job_runs_the_contributors_command_on_ubuntu
    job = workflow("projects-on-master.yml").dig("jobs", "projects-on-master")

    assert_equal("ubuntu-latest", job["runs-on"])
    assert_equal(["mise run test:projects-on-master"], job["steps"].filter_map { |step| step["run"] })
  end

  def test_its_job_takes_its_rubies_from_mise
    steps = workflow("projects-on-master.yml").dig("jobs", "projects-on-master", "steps")

    assert_equal(%w[actions/checkout jdx/mise-action], steps.filter_map { |step| step["uses"]&.split("@")&.first })
  end
end
