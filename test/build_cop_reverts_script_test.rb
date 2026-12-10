# frozen_string_literal: true

require_relative "support/build_cop_script_case"

# The file of reverts that .github/scripts/build-cop.sh gives the task: each
# commit of trunk that says it reverts one, and the commit it reverts. A red
# run stops blocking the cop once a commit it covers has been reverted.
class BuildCopRevertsScriptTest < Minitest::Test
  include BuildCopScriptCase

  def test_it_lists_each_revert_with_the_commit_it_reverts
    bad = pushed_commit("feat: bad")
    pushed_revert(bad)
    cop(origin_head, "wait")

    assert_equal("#{origin_head} #{bad}\n", reverts_seen)
  end

  def test_it_lists_none_when_trunk_has_no_revert
    cop(pushed_commit("feat: x"), "wait")

    assert_equal("", reverts_seen)
  end

  # Only a line that names a commit by its full hash is a revert.
  def test_a_message_that_only_mentions_a_revert_is_no_revert
    commit("fix: undo\n\nThis reverts commit abc, in a way.", "x.txt", "x\n")
    git(@work, "push", "--quiet", "origin", "trunk")
    cop(origin_head, "wait")

    assert_equal("", reverts_seen)
  end

  # A line that names a commit by its full hash says that the commit undoes
  # it, which only git can tell.
  def test_a_commit_that_names_another_without_undoing_it_is_no_revert
    bad = pushed_commit("feat: bad")
    pushed_commit("docs: say more\n\nThis reverts commit #{bad}.", "docs.txt", "docs\n")
    cop(origin_head, "wait")

    assert_equal("", reverts_seen)
  end

  def test_a_commit_that_names_one_trunk_lacks_is_no_revert
    pushed_commit("revert: gone\n\nThis reverts commit #{'a' * 40}.", "gone.txt", "gone\n")
    cop(origin_head, "wait")

    assert_equal("", reverts_seen)
  end

  def test_a_revert_made_after_other_changes_to_the_same_file_is_a_revert
    pushed_commit("feat: lines", "lines.txt", "a\nb\nc\nd\n")
    bad = pushed_commit("feat: change b", "lines.txt", "a\nB\nc\nd\n")
    pushed_commit("feat: change d", "lines.txt", "a\nB\nc\nD\n")
    revert = pushed_revert(bad)
    cop(revert, "wait")

    assert_equal("#{revert} #{bad}\n", reverts_seen)
  end

  def test_a_revert_whose_conflict_a_person_resolved_differently_is_no_revert
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    pushed_commit("feat: built on it", "shared.txt", "two\n")
    pushed_commit("revert: feat: bad\n\nThis reverts commit #{bad}.", "shared.txt", "three\n")
    cop(origin_head, "wait")

    assert_equal("", reverts_seen)
  end

  def test_a_commit_with_no_parent_is_reverted_by_nothing
    root = git(@work, "rev-list", "--max-parents=0", "HEAD").strip
    pushed_commit("revert: base\n\nThis reverts commit #{root}.", "base.txt", "")
    cop(origin_head, "wait")

    assert_equal("", reverts_seen)
  end

  # Without the option, every revert would be judged no revert.
  def test_a_git_without_the_option_of_merge_tree_stops_the_run
    bad = pushed_commit("feat: bad")
    pushed_revert(bad)
    File.write(File.join(@dir, "git.old"), "")
    out = failing_cop(origin_head, "wait")

    assert_includes(out, "needs git 2.40 or later")
  end

  # The reverts that the cop makes of a commit and the later commits that its
  # revert conflicts with are reverts to the next call.
  def test_the_reverts_the_cop_made_are_reverts
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    later = pushed_commit("feat: built on it", "shared.txt", "two\n")
    cop(bad, "revert", BUILD_COP_REVERT: "true")
    newest = origin_head
    cop(newest, "wait")

    assert_equal(2, reverts_seen.lines.size)
    assert_includes(reverts_seen, " #{later}\n")
    assert_includes(reverts_seen, " #{bad}\n")
  end

  # A revert that a later commit reverted is listed too: the task reads both.
  def test_a_revert_of_a_revert_is_listed_as_well
    bad = pushed_commit("feat: bad")
    git(@work, "revert", "--no-edit", bad)
    first = git(@work, "rev-parse", "HEAD").strip
    git(@work, "revert", "--no-edit", first)
    git(@work, "push", "--quiet", "origin", "trunk")
    cop(origin_head, "wait")

    assert_equal(["#{origin_head} #{first}", "#{first} #{bad}"], reverts_seen.lines(chomp: true))
  end
end
