# frozen_string_literal: true

require_relative "support/build_cop_attempts"

# How the build cop treats the attempts of a red run of ci.yml
# (.github/workflows/build-cop.yml): a run gets three attempts at most, a
# rerun that is going is waited for, a canceled attempt doesn't count, and
# jobs that no runner took are reported once the run has had its attempts.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class BuildCopAttemptsTest < Minitest::Test
  include BuildCopAttempts

  def test_a_rerun_that_is_going_is_waited_for
    step = cop(ci_run("e", 1, "success"), run_again("f", 2, "failure", nil))

    assert_equal(:wait, step.action)
    assert_says(step, commit("f"), "running again")
  end

  # C's rerun is going, and F's run, which is newer, is red: judging F first
  # could blame a commit for a failure that C's rerun may clear.
  def test_a_rerun_that_is_going_is_waited_for_before_a_newer_red_run_is_judged
    step = cop(ci_run("a", 1, "success"), run_again("c", 3, "failure", nil), ci_run("f", 2, "failure"))

    assert_equal(:wait, step.action)
    assert_says(step, commit("c"))
  end

  def test_the_first_attempt_that_is_going_is_no_rerun
    step = cop(ci_run("e", 1, "success"), ci_run("f", 2, nil))

    assert_equal(:none, step.action)
  end

  def test_a_canceled_rerun_does_not_count_so_the_failed_jobs_run_again
    step = cop(ci_run("e", 1, "success"), run_again("f", 2, "failure", "cancelled"))

    assert_equal([:rerun, commit("f"), 2], [step.action, step.commit, step.run])
  end

  def test_a_run_whose_second_rerun_was_canceled_too_is_left_for_a_person
    step = cop(ci_run("e", 1, "success"), run_again("f", 2, "failure", "cancelled", "cancelled"))

    assert_equal(:stuck, step.action)
    assert_says(step, "run 2", "3 attempts", "reverts nothing")
  end

  def test_a_second_attempt_that_failed_blames_the_commit_though_a_third_was_canceled
    step = cop(ci_run("e", 1, "success"), run_again("f", 2, "failure", "failure", "cancelled"))

    assert_equal([:bisect, commit("e")], [step.action, step.commit])
  end

  def test_a_run_whose_every_red_job_never_got_a_runner_runs_again
    step = cop(ci_run("e", 1, "success"), ci_run("f", 2, "failure", jobs: [runnerless_job(FAILED)]))

    assert_equal([:rerun, commit("f"), 2], [step.action, step.commit, step.run])
    assert_says(step, FAILED, "never got a runner")
  end

  def test_a_run_whose_second_attempt_got_no_runner_either_runs_again
    runnerless = ci_run("f", 2, "failure", run_attempt: 2, jobs: [runnerless_job(FAILED, 2)])
    step = cop(ci_run("e", 1, "success"), runnerless)

    assert_equal([:rerun, commit("f")], [step.action, step.commit])
  end

  def test_a_run_whose_third_attempt_got_no_runner_either_is_reported
    runnerless = ci_run("f", 2, "failure", run_attempt: 3, jobs: [runnerless_job(FAILED, 3)])
    step = cop(ci_run("e", 1, "success"), runnerless)

    assert_equal(:stuck, step.action)
    assert_says(step, "run 2", FAILED, "never got a runner", "3 attempts")
  end

  # A job that ran and failed names its commit whatever the jobs beside it did.
  def test_a_failed_job_that_ran_is_judged_by_the_commits_though_another_got_no_runner
    jobs = [job(FAILED, "failure"), runnerless_job(OTHER)]
    step = cop(ci_run("a", 1, "success"), ci_run("f", 2, "failure", jobs:))

    assert_equal([:bisect, commit("c")], [step.action, step.commit])
    refute_includes(step.reason, OTHER)
  end

  def test_a_job_that_was_canceled_after_it_ran_is_no_job_that_never_got_a_runner
    step = cop(ci_run("e", 1, "success"), ci_run("f", 2, "failure", jobs: [job(FAILED, "cancelled")]))

    assert_equal([:none, true], [step.action, step.reason.include?("no job that failed")])
  end

  def test_a_run_of_a_commit_between_that_got_no_runner_in_a_third_attempt_is_reported
    runnerless = bisect_run("c", 3, "failure", run_attempt: 3, jobs: [runnerless_job(FAILED, 3)])
    step = cop(*red_batch("a"), runnerless)

    assert_equal(:stuck, step.action)
    assert_says(step, "run 3", "3 attempts")
  end
end
