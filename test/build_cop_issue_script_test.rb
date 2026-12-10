# frozen_string_literal: true

require "json"
require_relative "support/build_cop_script_case"

# What .github/scripts/build-cop.sh tells people when no set of reverts applies
# cleanly: its run goes red, which reaches nobody (the run's actor is the
# account that started it), so it opens an issue labeled bug that names the red
# run, the blamed commit, and why nothing reverted, or comments on the issue
# it opened for that run already. It assigns and mentions nobody.
class BuildCopIssueScriptTest < Minitest::Test
  include BuildCopScriptCase

  RUN = "https://github.example/setdef/PokaYokeMutation/actions/runs/1"
  private_constant(:RUN)

  def test_a_commit_that_does_not_revert_cleanly_opens_a_bug_issue_naming_the_run_the_commit_and_why
    bad, why = unrevertable_commit
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")
    body = "The build cop blamed #{bad} for the red run #{RUN}, since setdef/PokaYokeMutation. " \
      "No set of reverts applies cleanly on trunk: #{why}. " \
      "It reverted nothing, so a person must revert it or fix trunk."

    assert_equal(["issue create --title The build cop could not revert #{bad} --label bug --body #{body}"], issue_calls)
  end

  def test_the_issue_assigns_nobody_and_mentions_nobody
    bad, = unrevertable_commit
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    refute_match(/--assignee|--project|--milestone|@/, issue_calls.join)
  end

  # The cop runs every half hour, and the run stays red.
  def test_a_second_call_on_the_same_red_run_comments_on_its_issue_and_opens_none
    bad, = unrevertable_commit
    File.write(File.join(@dir, "gh.issues"), JSON.generate([{ number: 7, body: "It blamed #{bad} for #{RUN}." }]))
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal(1, issue_calls.size)
    assert_match(/\Aissue comment 7 --body /, issue_calls.first)
  end

  # Run 1 is not run 12.
  def test_an_issue_for_another_red_run_is_not_this_ones
    bad, = unrevertable_commit
    File.write(File.join(@dir, "gh.issues"), JSON.generate([{ number: 7, body: "It blamed #{bad} for #{RUN}2." }]))
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_match(/\Aissue create /, issue_calls.first)
  end

  def test_the_run_still_fails_with_the_error_when_the_issue_cannot_be_opened
    bad, = unrevertable_commit
    FileUtils.touch(File.join(@dir, "gh.fail_issue"))
    out = failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_includes(out, "::error::#{bad} does not revert cleanly on trunk")
    assert_includes(out, "::warning::GitHub would not open an issue about run 1")
  end

  def test_a_commit_that_reverts_cleanly_opens_no_issue
    cop(pushed_commit("feat: bad"), "revert", BUILD_COP_REVERT: "true")

    assert_empty(issue_calls)
  end

  # The newest later commit that changed the file is a revert, which is a
  # person's to revert, so nothing reverts.
  private def unrevertable_commit
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    revert = pushed_commit("revert: feat: other", "shared.txt", "two\n")
    [bad, "the revert of #{bad} conflicts on shared.txt with #{revert}, which is a person's to revert"]
  end

  private def issue_calls
    gh_log.split(/^(?=issue )/).grep(/\Aissue (create|comment)/).map { |call| call.delete_suffix("\n") }
  end
end
