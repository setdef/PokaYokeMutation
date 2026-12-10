# frozen_string_literal: true

require_relative "support/workflow_runs"
require_relative "test_helper"
require "yaml"

# The runs that the tests of the runners (CiRunnersTest) count are the runs
# that GitHub starts for a workflow.
class WorkflowRunsTest < Minitest::Test
  parallelize_me!

  # The runs of the workflow in +yaml+, with the jobs of +others+ (each
  # file's name and text) for a job that calls one.
  def runs(yaml, **others)
    files = { "a.yml": yaml }.merge(others).to_h { |name, text| [name.to_s, YAML.safe_load(text)] }
    WorkflowRuns.new(files).of("a.yml")
  end

  def test_a_matrix_of_lists_gives_a_run_for_each_combination
    found = runs(<<~YAML)
      jobs:
        work:
          runs-on: ${{ matrix.os }}
          strategy: { matrix: { os: [a, b], ruby: [x, y, z] } }
          steps: []
    YAML

    assert_equal(%w[a a a b b b], found.map(&:runner))
  end

  def test_a_matrix_of_includes_gives_a_run_for_each_include
    found = runs(<<~YAML)
      jobs:
        work:
          runs-on: ${{ matrix.os }}
          strategy: { matrix: { include: [{ os: a }, { os: b }] } }
          steps: []
    YAML

    assert_equal(%w[a b], found.map(&:runner))
  end

  def test_a_job_with_no_matrix_gives_one_run_with_its_time_limit_or_none
    found = runs(<<~YAML)
      jobs:
        slow: { runs-on: x, timeout-minutes: 5, steps: [] }
        free: { runs-on: y, steps: [] }
    YAML

    assert_equal([["slow", "x", 5], ["free", "y", nil]], found.map { |run| [run.job, run.runner, run.minutes] })
  end

  def test_a_time_limit_is_read_from_the_matrix
    found = runs(<<~YAML)
      jobs:
        work:
          runs-on: x
          timeout-minutes: ${{ matrix.os == 'b' && 75 || 30 }}
          strategy: { matrix: { os: [a, b] } }
          steps: []
    YAML

    assert_equal([30, 75], found.map(&:minutes))
  end

  def test_a_step_starts_unless_its_condition_comes_to_false
    found = runs(<<~YAML)
      jobs:
        work:
          runs-on: x
          strategy: { matrix: { include: [{ skip: true }, {}] } }
          steps: [{ run: one }, { if: "${{ !matrix.skip }}", run: two },
            { if: matrix.skip, run: three }, { if: "inputs.version != ''", run: four }]
    YAML

    assert_equal([%w[one three four], %w[one two four]], found.map { |run| run.steps.map { |step| step["run"] } })
  end

  def test_a_job_that_calls_a_workflow_of_the_repository_has_the_runs_of_its_jobs
    found = runs(<<~CALLER, "b.yml": "jobs: { work: { runs-on: windows-latest, steps: [] } }")
      jobs:
        call:
          uses: ./.github/workflows/b.yml
    CALLER

    assert_equal(["windows-latest"], found.map(&:runner))
  end

  def test_a_job_that_calls_a_workflow_of_another_repository_has_no_runs
    found = runs(<<~YAML)
      jobs:
        call:
          uses: someone/else/.github/workflows/b.yml@main
    YAML

    assert_empty(found)
  end

  def test_a_matrix_that_it_has_no_rule_for_is_refused
    ["exclude: [{ os: a }]", "include: [{ os: b }]"].each do |extra|
      yaml = "jobs: { work: { runs-on: x, steps: [], strategy: { matrix: { os: [a], #{extra} } } } }"

      assert_raises(WorkflowRuns::Unsupported) { runs(yaml) }
    end
  end
end
