# frozen_string_literal: true

require_relative "support/build_cop_script_case"

# How .github/scripts/build-cop.sh reverts a commit whose files later commits
# on trunk changed: it reverts with it the later commits that its revert
# conflicts with, newest first, and no others.
class BuildCopRevertSetScriptTest < Minitest::Test
  include BuildCopScriptCase

  NAMED = %w[lib/name.rb sig/name.rbs test/name_test.rb].freeze
  private_constant(:NAMED)

  # One commit creates three files and the next changes them.
  def test_it_reverts_the_later_commit_that_changed_the_files_the_commit_created
    parent = git(@work, "rev-parse", "HEAD").strip
    bad = pushed_files("feat: add a name", NAMED, "one\n")
    later = pushed_files("refactor: rename", NAMED, "two\n")
    cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal([later, bad], reverts_on_trunk)
    assert_equal(tree(parent), tree("trunk"))
  end

  def test_it_leaves_a_later_commit_that_changed_other_files
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    later = pushed_commit("feat: built on it", "shared.txt", "two\n")
    pushed_commit("feat: other", "other.txt", "other\n")
    cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal([later, bad], reverts_on_trunk)
    assert_equal("other\n", git(@dir, "--git-dir", @origin, "show", "trunk:other.txt"))
  end

  # The revert of the later commit conflicts in turn with a newer one, on a
  # file the blamed commit never changed.
  def test_it_reverts_as_many_later_commits_as_the_reverts_conflict_with
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    middle = pushed_files("feat: built on it", %w[shared.txt more.txt], "two\n")
    pushed_commit("feat: other", "other.txt", "other\n")
    newest = pushed_commit("feat: built on that", "more.txt", "three\n")
    cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal([newest, middle, bad], reverts_on_trunk)
  end

  def test_it_pushes_the_reverts_as_one_push
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    pushed_commit("feat: built on it", "shared.txt", "two\n")
    File.write(File.join(@origin, "hooks", "pre-receive"), "#!/bin/sh\necho push >>\"#{@dir}/pushes\"\n", perm: 0o755)
    cop(bad, "revert", BUILD_COP_REVERT: "true")

    assert_equal(1, File.readlines(File.join(@dir, "pushes")).size)
  end

  def test_the_run_says_which_commits_it_reverted_and_why
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    later = pushed_commit("feat: built on it", "shared.txt", "two\n")
    summary = File.join(@dir, "summary.txt")
    cop(bad, "revert", BUILD_COP_REVERT: "true", GITHUB_STEP_SUMMARY: summary)
    why = /^Reverted #{later} on trunk as \h{40}, since the revert of #{bad} conflicts with it on shared\.txt\.$/

    assert_match(why, File.read(summary))
    assert_includes(File.read(summary), "Reverted #{bad} on trunk as #{origin_head}.\n")
  end

  def test_the_revert_of_a_later_commit_says_why_it_was_reverted
    bad = pushed_commit("feat: bad", "shared.txt", "one\n")
    later = pushed_commit("feat: built on it", "shared.txt", "two\n")
    cop(bad, "revert", BUILD_COP_REVERT: "true")
    message = git(@dir, "--git-dir", @origin, "log", "-1", "--format=%B", "trunk~1")

    assert_match(/\Arevert: feat: built on it\n/, message)
    assert_includes(message, "This reverts commit #{later}.")
    assert_includes(message.tr("\n", " "), "with #{bad}, which it found turned trunk red")
  end

  private def pushed_files(subject, paths, text)
    paths.each do |path|
      FileUtils.mkdir_p(File.dirname(File.join(@work, path)))
      File.write(File.join(@work, path), text)
    end
    git(@work, "add", "--all")
    git(@work, "-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "--quiet", "-m", subject)
    git(@work, "push", "--quiet", "origin", "trunk")
    git(@work, "rev-parse", "HEAD").strip
  end

  private def reverts_on_trunk
    log = git(@dir, "--git-dir", @origin, "log", "--reverse", "--format=%B", "trunk")
    log.scan(/^This reverts commit (\h{40})\.$/).flatten
  end

  private def tree(revision)
    git(@dir, "--git-dir", @origin, "ls-tree", "-r", revision)
  end
end
