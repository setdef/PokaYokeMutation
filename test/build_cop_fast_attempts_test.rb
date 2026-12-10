# frozen_string_literal: true

require_relative "support/build_cop_attempts"

# How the build cop treats the attempts of a red run of fast.yml
# (.github/workflows/build-cop.yml): a run gets three attempts at most, a
# rerun that is going is waited for, a canceled attempt doesn't count, and
# jobs that no runner took are reported once the run has had its attempts.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class BuildCopFastAttemptsTest < Minitest::Test
  include BuildCopAttempts

  def test_a_rerun_that_is_going_is_waited_for_before_a_newer_red_run_is_judged
    step = cop(fast: [fast_run("b", 1, "success"), fast_again("c", 2, "failure", nil), fast_run("e", 3, "failure")])

    assert_equal(:wait, step.action)
    assert_says(step, "Fast", commit("c"), "running again")
  end

  def test_a_canceled_rerun_does_not_count_so_the_failed_jobs_run_again
    step = cop(fast: [fast_run("b", 1, "success"), fast_again("c", 2, "failure", "cancelled")])

    assert_equal([:rerun, commit("c"), 102], [step.action, step.commit, step.run])
  end

  def test_a_run_whose_second_rerun_was_canceled_too_is_left_for_a_person
    step = cop(fast: [fast_run("b", 1, "success"), fast_again("c", 2, "failure", "cancelled", "cancelled")])

    assert_equal(:stuck, step.action)
    assert_says(step, "run 102", FAST_FAILED, "3 attempts", "reverts nothing")
  end

  def test_a_second_attempt_that_failed_blames_the_commit_though_a_third_was_canceled
    step = cop(fast: [fast_run("b", 1, "success"), fast_again("c", 2, "failure", "failure", "cancelled")])

    assert_equal([:revert, commit("c"), 102], [step.action, step.commit, step.run])
  end

  def test_a_run_whose_every_red_job_never_got_a_runner_runs_again
    stranded = fast_run("c", 2, "failure", jobs: [runnerless_job(FAST_FAILED)])
    step = cop(fast: [fast_run("b", 1, "success"), stranded])

    assert_equal([:rerun, commit("c"), 102], [step.action, step.commit, step.run])
    assert_says(step, FAST_FAILED, "never got a runner")
  end

  def test_a_run_whose_third_attempt_got_no_runner_either_is_reported
    stranded = fast_run("c", 2, "failure", run_attempt: 3, jobs: [runnerless_job(FAST_FAILED, 3)])
    step = cop(fast: [fast_run("b", 1, "success"), stranded])

    assert_equal(:stuck, step.action)
    assert_says(step, "run 102", FAST_FAILED, "never got a runner", "3 attempts")
  end
end
