# frozen_string_literal: true

require_relative "fake_github"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../../tasks/build_cop"
require "json"
require "stringio"
require "tmpdir"
require "uri"

# Helpers for the tests of how the build cop finds the commit that turned
# trunk's full run red. Each case is a trunk of six commits, A the oldest and F
# the newest, whose runs FakeGitHub serves at GitHub's paths, in the shape
# GitHub's API gives them. A run is a Hash with symbol keys, which
# +JSON.generate+ turns into the strings GitHub's API has.
module BuildCopCase
  COMMITS = ("a".."f").map { |name| name * 40 }
    .freeze
  private_constant(:COMMITS)

  NOW = Time.utc(2026, 11, 23, 12)
  REPOSITORY = "setdef/PokaYokeMutation"
  # What GitHub's runs give the script that runs the cop, which the tests
  # change or take away by name.
  ENVIRONMENT = { GITHUB_REPOSITORY: REPOSITORY, GITHUB_API_URL: FakeGitHub::API }.freeze
  private_constant(:NOW, :REPOSITORY, :ENVIRONMENT)

  # The job that failed in F's run, and another that the failure leaves be.
  FAILED = "Gate on Ruby 4.0, windows-latest"
  OTHER = "Tests on Prism 1.7.0, Ruby 4.0"
  # The job of Cutter's release workflow that ci.yml calls, as GitHub names it
  # in a run's jobs: the calling job's name, and the called job's.
  RELEASE = "release / release"
  private_constant(:FAILED, :OTHER, :RELEASE)

  # The jobs of fast.yml, and the query the cop reads its runs with.
  FAST_GATE = "Gate on Ruby 4.0, ubuntu-latest"
  FAST_FAILED = "Tests on Ruby 4.0, windows-latest"
  FAST_QUERY = { branch: "trunk", event: "push" }.freeze
  # What a job that a runner took has, which one that no runner took has not.
  TAKEN = { runner_name: "GitHub Actions 1", steps: [{ name: "Set up job" }] }.freeze
  private_constant(:FAST_GATE, :FAST_FAILED, :FAST_QUERY, :TAKEN)

  def assert_says(step, *facts)
    facts.each { |fact| assert_includes(step.reason, fact) }
  end

  def commit(name)
    name * 40
  end

  def ci_run(name, id, conclusion, **fields)
    attempt = fields.fetch(:run_attempt, 1)
    state = (conclusion == "failure") ? "failure" : "success"
    push = { id:, head_sha: commit(name), head_branch: "trunk", event: "push", run_attempt: attempt }
    ending = { status: conclusion ? "completed" : "in_progress", conclusion:, jobs: [job(FAILED, state, attempt)] }
    push.merge(ending, fields)
  end

  def bisect_run(name, id, conclusion, **fields)
    ci_run(name, id, conclusion, head_branch: "bisect/#{name}", **fields)
  end

  def second_failure(name, id)
    bisect_run(name, id, "failure", run_attempt: 2, jobs: [job(FAILED, "failure", 2)])
  end

  # A job that a runner took, so it has a runner's name and steps.
  def job(name, conclusion, attempt = 1)
    { name:, status: "completed", conclusion:, run_attempt: attempt }.merge(TAKEN)
  end

  def red_batch(green)
    [ci_run(green, 1, "success"), ci_run("f", 2, "failure")]
  end

  # A run of fast.yml on trunk for +name+'s commit, with ids from 100 up, so
  # that no run of ci.yml has the same. Its jobs are the two that fast.yml
  # has, and the one that failed is the one on Windows.
  def fast_run(name, id, conclusion, jobs: nil, **fields)
    attempt = fields.fetch(:run_attempt, 1)
    state = (conclusion == "failure") ? "failure" : "success"
    jobs ||= [job(FAST_GATE, "success", attempt), job(FAST_FAILED, state, attempt)]
    ci_run(name, id + 100, conclusion, jobs:, **fields)
  end

  def fast_failed_again(name, id)
    jobs = [job(FAST_GATE, "success", 1), job(FAST_FAILED, "failure", 2)]
    fast_run(name, id, "failure", run_attempt: 2, jobs:)
  end

  def cop(*runs, reverts: [], fast: [])
    serve(*runs, fast:) do
      cop = BuildCop.new(repository: REPOSITORY, token: "secret", api: FakeGitHub::API, pause: 0, now: NOW)
      cop.call(COMMITS.reverse, reverts)
    end
  end

  def serve(*runs, fast: [], &)
    github_serving(routes(runs, "ci.yml").merge(routes(fast, "fast.yml", **FAST_QUERY)), &)
  end

  # BuildCop.main as the script runs it: the commits and the reverts in files
  # of a folder that is gone when it returns, the token on standard input, and
  # ENVIRONMENT changed by +extra+, in which nil takes a variable away.
  def run_main(extra = {}, token: "secret\n", now: NOW, reverts: "", commits: COMMITS.reverse.join("\n"))
    Dir.mktmpdir do |dir|
      commits_path = File.join(dir, "commits.txt")
      File.write(commits_path, "#{commits}\n")
      reverts_path = File.join(dir, "reverts.txt")
      File.write(reverts_path, reverts)
      env = ENVIRONMENT.merge(extra).compact.transform_keys(&:to_s)
      BuildCop.main(commits_path, reverts_path, env:, input: StringIO.new(token), now:)
    end
  end

  def github_serving(routes, &)
    FakeGitHub.new(routes).serving(&)
  end

  private def routes(runs, workflow, **query)
    listing = runs.map { |run| run.except(:jobs, :attempts) }
    routes = { runs_path(workflow, **query) => [200, JSON.generate(total_count: runs.size, workflow_runs: listing)] }
    runs.each { |run| routes.update(run_routes(run)) }
    routes
  end

  # What GitHub gives for a run: its jobs, and for each earlier attempt the
  # run as it was then and its jobs.
  private def run_routes(run)
    id = run[:id]
    earlier = run.fetch(:attempts, {}).map { |number, attempt| attempt_routes(id, number, attempt) }
    earlier.reduce({ jobs_path(id) => jobs_answer(run[:jobs]) }, :merge)
  end

  private def attempt_routes(id, number, attempt)
    path = "/repos/#{REPOSITORY}/actions/runs/#{id}/attempts/#{number}"
    run = [200, JSON.generate(attempt.except(:jobs))]
    { path => run, "#{path}/jobs?per_page=50&page=1" => jobs_answer(attempt[:jobs]) }
  end

  private def jobs_answer(jobs)
    [200, JSON.generate(total_count: jobs.size, jobs:)]
  end

  private def runs_path(workflow, **query)
    query = URI.encode_www_form(created: ">=2026-11-20", exclude_pull_requests: true, **query, per_page: 50, page: 1)
    "/repos/#{REPOSITORY}/actions/workflows/#{workflow}/runs?#{query}"
  end

  private def jobs_path(id)
    "/repos/#{REPOSITORY}/actions/runs/#{id}/jobs?filter=latest&per_page=50&page=1"
  end
end
