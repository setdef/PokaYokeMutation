# frozen_string_literal: true

require_relative "support/build_cop_case"

# How the build cop reads the release job that ci.yml calls after the gates
# (.github/workflows/ci.yml): it runs on trunk and for a tag, and on a bisect
# branch it passes with a notice and does nothing. When the gates of a trial
# fail, GitHub skips the job, as it does on trunk. A trial passes the job
# whatever the commit did, so the cop never bisects or reverts for it.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares.
class BuildCopReleaseJobTest < Minitest::Test
  include BuildCopCase

  def test_a_run_on_trunk_whose_release_job_passed_is_green
    green = ci_run("a", 1, "success", jobs: [job(FAILED, "success"), job(RELEASE, "success")])
    step = cop(green, ci_run("f", 2, "failure"))

    assert_equal([:bisect, commit("c")], [step.action, step.commit])
  end

  def test_a_run_on_trunk_whose_release_job_failed_is_not_green
    red = ci_run("a", 1, "failure", jobs: [job(FAILED, "success"), job(RELEASE, "failure")])
    step = cop(red, ci_run("f", 2, "failure"))

    assert_equal([:none, true], [step.action, step.reason.include?("no commit of the last 3 days")])
  end

  # The release job passes in every trial, so a trial can't tell whether a
  # commit broke it, and the cop judges a red run by its other failed jobs.
  def test_a_run_on_trunk_whose_release_job_and_a_gate_failed_is_judged_by_the_gate_alone
    broken = ci_run("f", 2, "failure", jobs: [job(FAILED, "failure"), job(RELEASE, "failure")])
    step = cop(ci_run("a", 1, "success"), broken)

    assert_equal([:bisect, true, false], [step.action, step.reason.include?(FAILED), step.reason.include?(RELEASE)])
  end

  # The trial's release job passes, so its gates alone say what the commit
  # did.
  def test_a_trial_whose_gates_passed_is_good_though_the_release_job_ran
    trial = bisect_run("c", 3, "success", jobs: [job(FAILED, "success"), job(RELEASE, "success")])
    step = cop(*red_batch("a"), trial)

    assert_equal([:bisect, commit("d")], [step.action, step.commit])
  end

  # GitHub skips the release job of a trial whose gates failed.
  def test_a_trial_whose_gates_failed_is_bad_though_the_release_job_was_skipped
    broken = ci_run("f", 2, "failure", jobs: [job(FAILED, "failure"), job(RELEASE, "failure")])
    trial = bisect_run("c", 3, "failure", jobs: [job(FAILED, "failure"), skipped(RELEASE)])
    step = cop(ci_run("a", 1, "success"), broken, trial)

    assert_equal([:bisect, commit("b")], [step.action, step.commit])
  end

  # A trial of a commit whose ci.yml skips the release job on a bisect branch
  # is judged by its gates alone.
  def test_a_trial_that_skipped_the_release_job_is_good_when_the_gates_passed
    trial = bisect_run("c", 3, "success", jobs: [job(FAILED, "success"), skipped(RELEASE)])
    step = cop(*red_batch("a"), trial)

    assert_equal([:bisect, commit("d")], [step.action, step.commit])
  end

  # A trial can't judge the release job, so a trunk run that only it turned red
  # is not bisected. The cop runs the job again, as it runs any failed job
  # before it judges.
  def test_a_trunk_run_red_for_the_release_job_alone_has_it_run_again_without_bisecting
    broken = ci_run("f", 2, "failure", jobs: [job(FAILED, "success"), job(RELEASE, "failure")])
    step = cop(ci_run("a", 1, "success"), broken)

    assert_equal([:rerun, commit("f"), 2], [step.action, step.commit, step.run])
  end

  def test_a_release_job_that_passed_on_its_rerun_leaves_nothing_to_judge
    passed = ci_run("f", 2, "success", run_attempt: 2, jobs: [job(FAILED, "success", 2), job(RELEASE, "success", 2)])
    step = cop(ci_run("a", 1, "success"), passed)

    assert_equal(:none, step.action)
  end

  # The cop reverts nothing, whatever the trials say, and says why to a person.
  def test_a_release_job_that_failed_again_on_trunk_is_left_to_a_person_with_nothing_reverted
    broken = ci_run("f", 2, "failure", run_attempt: 2, jobs: [job(FAILED, "success", 2), job(RELEASE, "failure", 2)])
    step = cop(ci_run("a", 1, "success"), broken, *passing_trials("c", "d", "e"))

    assert_equal([:unjudgeable, commit("f"), 2], [step.action, step.commit, step.run])
    assert_says(step, RELEASE, "bisection can't tell which commit", "reverts nothing")
  end

  # The gate fails in the commit's run too, so the gate alone names the commit.
  def test_a_gate_and_the_release_job_that_failed_again_on_trunk_get_the_newest_commit_reverted
    jobs = [job(FAILED, "failure", 2), job(RELEASE, "failure", 2)]
    broken = ci_run("f", 2, "failure", run_attempt: 2, jobs:)
    step = cop(ci_run("a", 1, "success"), broken, *passing_trials("c", "d", "e"))

    facts = [step.action, step.commit, step.reason.include?(FAILED), step.reason.include?(RELEASE)]

    assert_equal([:revert, commit("f"), true, false], facts)
  end

  private def passing_trials(*names)
    names.each_with_index.map do |name, index|
      bisect_run(name, index + 3, "success", jobs: [job(FAILED, "success"), job(RELEASE, "success")])
    end
  end

  # A job that GitHub skipped, which no runner took and which ran no step.
  private def skipped(name)
    job(name, "skipped").merge(runner_name: nil, steps: [])
  end
end
