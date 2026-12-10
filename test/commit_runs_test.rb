# frozen_string_literal: true

require_relative "support/fake_github"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative "../tasks/commit_runs"
require_relative "../tasks/github_api"

# tasks/commit_runs.rb: the verdict on a commit rests on a run, except the
# verdict that a commit has no run.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class CommitRunsTest < Minitest::Test
  RUN = {
    id: 1,
    event: "push",
    head_sha: "a",
    head_branch: "trunk",
    status: "completed",
    conclusion: "success",
    run_attempt: 1,
  }.freeze
  private_constant(:RUN)

  def test_a_verdict_gives_the_run_it_rests_on
    run = GitHubAPI::Run.from_api(JSON.parse(JSON.generate(RUN)))

    assert_same(run, CommitRuns::Verdict.new(:good, run).run!)
  end

  def test_a_verdict_that_has_no_run_refuses_to_give_one
    error = assert_raises(KeyError) { CommitRuns::Verdict.new(:none, nil).run! }

    assert_equal("a verdict of none rests on no run", error.message)
  end

  # A branch named trunk-old is not trunk, though its name starts with trunk.
  def test_a_run_on_a_branch_whose_name_starts_with_trunk_is_no_run_on_trunk
    runs = [ci_run(1, "trunk", "success"), ci_run(2, "trunk-old", "failure")]

    assert_equal(:good, CommitRuns.new(runs, jobs_of_each_passing).state_on_trunk("a"))
  end

  def test_a_commit_with_runs_on_other_branches_only_has_no_run_on_trunk
    runs = [ci_run(1, "trunk-old", "failure")]

    assert_equal(:none, CommitRuns.new(runs, jobs_of_each_passing).state_on_trunk("a"))
  end

  def test_a_verdict_counts_only_the_branches_that_start_with_the_prefix_it_is_given
    runs = [ci_run(1, "bisect/a", "failure"), ci_run(2, "trunk", "success")]
    verdict = CommitRuns.new(runs, jobs_of_each_passing).verdict("a", ["test"], only: "bisect/")

    assert_equal(1, verdict.run!.id)
  end

  private def ci_run(id, branch, conclusion)
    GitHubAPI::Run.from_api(JSON.parse(JSON.generate(RUN.merge(id:, head_branch: branch, conclusion:))))
  end

  private def jobs_of_each_passing
    job = GitHubAPI::Job.new(name: "test", conclusion: "success", run_attempt: 1, runnerless: false)
    Object.new.tap { |github| github.define_singleton_method(:jobs) { |_run| [job] } }
  end
end
