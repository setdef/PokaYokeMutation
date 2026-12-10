# frozen_string_literal: true

require_relative("support/scratch_clone")
require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")
require_relative("../tasks/markdown_readers")

# Checks GateImpact and MarkdownReaders against a real working copy, since a
# stand-in for git can't show what git does with a rename, a deletion, an
# untracked file, or an ignored one.
class GateWorkTreeTest < Minitest::Test
  include ScratchClone

  parallelize_me!

  def setup
    super
    @green = commit("green", "docs/a.md", "one\n")
  end

  # Runs a git command as an Array of words, as the task's lambda does.
  def run_git
    -> (command) { git(@work, *command.drop(1)) }
  end

  def write(path, text = "text\n")
    FileUtils.mkdir_p(File.dirname(File.join(@work, path)))
    File.write(File.join(@work, path), text)
  end

  def changed
    GateImpact.since(@green, run_git).changed.sort
  end

  def test_a_file_edited_since_the_commit_is_changed
    write("docs/a.md", "two\n")

    assert_equal(%w[docs/a.md], changed)
  end

  def test_a_file_committed_since_the_commit_is_changed
    commit("later", "docs/b.md", "text\n")

    assert_equal(%w[docs/b.md], changed)
  end

  def test_a_file_moved_away_is_changed_under_both_names
    git(@work, "mv", "docs/a.md", "docs/moved.md")

    assert_equal(%w[docs/a.md docs/moved.md], changed)
  end

  def test_a_deleted_file_is_changed
    File.delete(File.join(@work, "docs/a.md"))

    assert_equal(%w[docs/a.md], changed)
  end

  def test_a_file_in_conflict_after_a_rebase_is_changed
    git(@work, "checkout", "--quiet", "-b", "topic")
    @green = commit("mine", "docs/a.md", "mine\n")
    git(@work, "checkout", "--quiet", "trunk")
    commit("theirs", "docs/a.md", "theirs\n")
    git(@work, "checkout", "--quiet", "topic")

    assert_raises(Minitest::Assertion) { git(@work, "rebase", "--quiet", "trunk") }
    assert_equal(%w[docs/a.md], changed)
  end

  def commented
    GateImpact.since(@green, run_git, -> (path) { File.read(File.join(@work, path)) }).commented
  end

  def test_a_signature_whose_comment_lines_alone_differ_is_found
    @green = commit("signature", "sig/a.rbs", "# Says hello.\nmodule A\nend\n")
    write("sig/a.rbs", "# Returns a greeting.\nmodule A\nend\n")

    assert_equal(%w[sig/a.rbs], commented)
  end

  def test_a_signature_whose_declarations_differ_is_not
    @green = commit("signature", "sig/a.rbs", "# Says hello.\nmodule A\nend\n")
    write("sig/a.rbs", "# Says hello.\nmodule B\nend\n")

    assert_empty(commented)
  end

  def test_a_new_signature_is_not_even_with_comment_lines_alone
    write("sig/a.rbs", "# Says hello.\n")

    assert_empty(commented)
  end

  def test_a_deleted_signature_is_not
    @green = commit("signature", "sig/a.rbs", "# Says hello.\n")
    File.delete(File.join(@work, "sig/a.rbs"))

    assert_empty(commented)
  end

  def test_a_commit_that_does_not_exist_fails_instead_of_comparing_nothing
    assert_raises(Minitest::Assertion) { GateImpact.since("no-such-commit", run_git) }
  end

  def test_an_untracked_file_is_changed
    write("docs/new.md")

    assert_equal(%w[docs/new.md], changed)
  end

  def test_an_ignored_file_is_not_changed
    @green = commit("ignore", ".gitignore", "tmp/\n")
    write("tmp/ignored.md")

    assert_empty(changed)
  end

  def test_the_markdown_files_are_the_tracked_and_the_untracked_ones_that_git_does_not_ignore
    @green = commit("ignore", ".gitignore", "tmp/\n")
    write("tmp/ignored.md")
    write("docs/new.md")
    write("lib/a.rb")

    assert_equal(%w[docs/a.md docs/new.md], MarkdownReaders.files(run_git).sort)
  end
end
