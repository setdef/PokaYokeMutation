# frozen_string_literal: true

require_relative "support/build_cop_script_case"

# What .github/scripts/build-cop.sh does when it cannot make the revert: a
# commit whose revert conflicts with a later revert, which no revert of later
# commits can undo, and an origin that keeps refusing the push. Either way the
# cop's run goes red, which calls a person.
class BuildCopRevertFailureScriptTest < Minitest::Test
  include BuildCopScriptCase

  # The newest later commit that changed the file the revert conflicts on is a
  # revert, which is a person's to revert. A person decides what to do, so the
  # cop's run goes red and leaves trunk and the clone as they were.
  def test_a_commit_that_does_not_revert_cleanly_fails_the_run_and_leaves_trunk_alone
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    revert = pushed_commit("revert: feat: other", "shared.txt", "two\n")
    before = origin_head
    out = failing_cop(bad, "revert", BUILD_COP_REVERT: "true")
    why = "the revert of #{bad} conflicts on shared.txt with #{revert}, which is a person's to revert"

    assert_includes(out, "::error::#{bad} does not revert cleanly on trunk: #{why}: setdef/PokaYokeMutation")
    assert_equal(before, origin_head)
  end

  # The cop has reverted one later commit when the blamed commit's revert
  # conflicts with a revert.
  def test_a_commit_that_does_not_revert_cleanly_leaves_no_revert_half_done
    File.write(File.join(@work, "a.txt"), "one\n")
    bad = pushed_commit("feat: bad", "b.txt", "one\n")
    pushed_commit("revert: feat: other", "a.txt", "two\n")
    pushed_commit("feat: built on it", "b.txt", "two\n")
    before = origin_head
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal(before, git(@work, "rev-parse", "HEAD").strip)
    assert_empty(git(@work, "status", "--porcelain", "--untracked-files=no"))
    refute_includes(gh_log, "workflow run")
  end

  # A merge commit has no revert without a side to keep, so a later merge
  # commit that the blamed commit's revert conflicts with is a person's to
  # revert, as a later revert is.
  def test_a_later_merge_commit_that_the_revert_conflicts_with_fails_the_run
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    merge = pushed_merge("shared.txt")
    before = origin_head
    out = failing_cop(bad, "revert", BUILD_COP_REVERT: "true")
    why = "the revert of #{bad} conflicts on shared.txt with #{merge}, which is a merge commit, a person's to revert"

    assert_includes(out, "::error::#{bad} does not revert cleanly on trunk: #{why}: setdef/PokaYokeMutation")
    assert_equal(before, origin_head)
  end

  # The origin refuses every push, as it does while trunk keeps moving.
  def test_it_fails_the_run_when_trunk_moves_under_every_try_to_push_the_revert
    bad = pushed_commit("feat: bad")
    before = origin_head
    refusing_every_push
    out = failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_match(/::error::trunk moved under every try to revert #{bad}/, out)
    assert_equal(before, origin_head)
  end

  def test_it_tries_three_times_to_push_the_revert
    bad = pushed_commit("feat: bad")
    refusing_every_push
    failing_cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal(3, File.readlines(File.join(@dir, "pushes")).size)
    refute_path_exists(File.join(@dir, "gh.log"))
  end

  # A merge of a branch that changed +path+ into trunk, which has a commit
  # of its own since the branch left it.
  private def pushed_merge(path)
    git(@work, "checkout", "--quiet", "-b", "side")
    commit("feat: side", path, "two\n")
    git(@work, "checkout", "--quiet", "trunk")
    commit("feat: trunk", "trunk.txt", "trunk\n")
    git(@work, "merge", "--quiet", "--no-ff", "-m", "merge side", "side")
    git(@work, "push", "--quiet", "origin", "trunk")
    git(@work, "rev-parse", "HEAD").strip
  end

  private def refusing_every_push
    File.write(File.join(@origin, "hooks", "pre-receive"), <<~SH, perm: 0o755)
      #!/bin/sh
      echo push >>"#{@dir}/pushes"
      exit 1
    SH
  end
end
