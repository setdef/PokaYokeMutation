# frozen_string_literal: true

require "json"
require_relative "support/build_cop_script_case"

# What .github/scripts/build-cop.sh does for a red run that only a job turned
# red which no trial can judge, such as the release job: it reverts nothing,
# and it opens an issue labeled bug that names the red run and says why, or
# comments on the issue it opened for that run. Its own run stays green.
class BuildCopUnjudgeableScriptTest < Minitest::Test
  include BuildCopScriptCase

  RUN = "https://github.example/setdef/PokaYokeMutation/actions/runs/1"
  private_constant(:RUN)

  def test_a_run_no_trial_can_judge_opens_a_bug_issue_with_the_reason_and_where_to_read_the_log
    out = cop(pushed_commit("feat: x"), "unjudgeable")
    body = "The build cop found #{RUN} red: setdef/PokaYokeMutation. Read the failed job's log on that run's page."

    title = "The build cop cannot tell which commit turned trunk red"

    assert_equal(["issue create --title #{title} --label bug --body #{body}"], issue_calls)
    assert_match(%r{^::warning::The build cop cannot blame a commit for run 1: setdef/PokaYokeMutation$}, out)
  end

  def test_it_reverts_nothing_and_assigns_and_mentions_nobody
    bad = pushed_commit("feat: x")
    before = origin_head
    cop(bad, "unjudgeable", BUILD_COP_REVERT: "true")

    assert_equal(before, origin_head)
    refute_match(/--assignee|--project|--milestone|@/, issue_calls.join)
  end

  # The cop runs every half hour.
  def test_a_second_call_on_the_same_red_run_comments_on_its_issue_and_opens_none
    bad = pushed_commit("feat: x")
    File.write(File.join(@dir, "gh.issues"), JSON.generate([{ number: 7, body: "The build cop found #{RUN} red." }]))
    cop(bad, "unjudgeable")

    assert_equal(1, issue_calls.size)
    assert_match(/\Aissue comment 7 --body /, issue_calls.first)
  end

  # Run 1 is not run 12.
  def test_an_issue_for_another_red_run_is_not_this_ones
    bad = pushed_commit("feat: x")
    File.write(File.join(@dir, "gh.issues"), JSON.generate([{ number: 7, body: "It found #{RUN}2 red." }]))
    cop(bad, "unjudgeable")

    assert_match(/\Aissue create /, issue_calls.first)
  end

  def test_the_run_stays_green_with_a_warning_when_the_issue_cannot_be_opened
    FileUtils.touch(File.join(@dir, "gh.fail_issue"))
    out = cop(pushed_commit("feat: x"), "unjudgeable")

    assert_includes(out, "::warning::GitHub would not open an issue about run 1")
  end

  def test_a_dry_run_opens_no_issue
    cop(pushed_commit("feat: x"), "unjudgeable", BUILD_COP_DRY_RUN: "true", push_token: "")

    assert_empty(issue_calls)
  end

  private def issue_calls
    gh_log.split(/^(?=issue )/).grep(/\Aissue (create|comment)/).map { |call| call.delete_suffix("\n") }
  end
end
