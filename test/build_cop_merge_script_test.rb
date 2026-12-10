# frozen_string_literal: true

require_relative "support/build_cop_script_case"

# What .github/scripts/build-cop.sh does with a merge commit that it is to
# revert: git reverts one only when told which of its parents to keep, which
# the cop can't know, so it reports the commit and reverts nothing.
class BuildCopMergeScriptTest < Minitest::Test
  include BuildCopScriptCase

  REVERT = { BUILD_COP_REVERT: "true" }.freeze
  private_constant(:REVERT)

  def test_a_merge_commit_is_reported_and_not_reverted
    merge = pushed_merge
    before = origin_head

    assert_match(/::warning::.*#{merge} \(merge side\), which is a merge commit/, cop(merge, "revert", REVERT))
    assert_equal(before, origin_head)
  end

  def test_a_merge_commit_is_reported_whether_or_not_the_cop_may_revert
    assert_match(/which is a merge commit/, cop(pushed_merge, "revert"))
  end

  def test_a_merge_commit_opens_no_issue
    cop(pushed_merge, "revert", REVERT)

    refute_path_exists(File.join(@dir, "gh.log"))
  end

  def test_a_commit_that_says_merge_is_no_merge_commit
    bad = pushed_commit("feat: merge two lists")
    cop(bad, "revert", REVERT)
    message = git(@dir, "--git-dir", @origin, "log", "-1", "--format=%B", "trunk")

    assert_match(/\Arevert: feat: merge two lists\n/, message)
  end

  private def pushed_merge
    git(@work, "checkout", "--quiet", "-b", "side")
    commit("feat: on a side", "side.txt", "side\n")
    git(@work, "checkout", "--quiet", "trunk")
    commit("feat: on trunk", "trunk.txt", "trunk\n")
    git(@work, "merge", "--quiet", "--no-ff", "-m", "merge side", "side")
    git(@work, "push", "--quiet", "origin", "trunk")
    git(@work, "rev-parse", "HEAD").strip
  end
end
