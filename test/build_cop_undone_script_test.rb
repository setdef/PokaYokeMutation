# frozen_string_literal: true

require_relative "support/build_cop_script_case"

# What .github/scripts/build-cop.sh counts as a revert of the commit it is to
# revert: a commit that git shows undoes it, not one that only says so.
class BuildCopUndoneScriptTest < Minitest::Test
  include BuildCopScriptCase

  REVERT = { BUILD_COP_REVERT: "true" }.freeze
  private_constant(:REVERT)

  def test_a_commit_that_names_the_commit_without_undoing_it_is_no_revert
    bad = pushed_commit("feat: bad")
    pushed_commit("docs: say more\n\nThis reverts commit #{bad}.", "docs.txt", "docs\n")
    cop(bad, "revert", REVERT)

    assert_match(/\Arevert: feat: bad\n/, trunks_message)
  end

  def test_a_commit_that_undoes_only_part_of_the_commit_is_no_revert
    bad = pushed_files("feat: bad", %w[one.txt two.txt])
    git(@work, "rm", "--quiet", "one.txt")
    git(@work, "commit", "--quiet", "-m", "revert: feat: bad\n\nThis reverts commit #{bad}.")
    git(@work, "push", "--quiet", "origin", "trunk")
    cop(bad, "revert", REVERT)

    assert_includes(trunks_message, "turned trunk red")
  end

  def test_a_revert_that_a_person_gave_another_message_is_a_revert
    bad = pushed_commit("feat: bad")
    revert = pushed_revert(bad, "revert: feat: bad\n\nIt broke the build.\n\nThis reverts commit #{bad}.")

    assert_includes(cop(bad, "revert", REVERT), "already as #{revert};")
  end

  private def trunks_message
    git(@dir, "--git-dir", @origin, "log", "-1", "--format=%B", "trunk")
  end

  private def pushed_files(subject, names)
    names.each { |name| File.write(File.join(@work, name), "#{name}\n") }
    git(@work, "add", "--all")
    git(@work, "commit", "--quiet", "-m", subject)
    git(@work, "push", "--quiet", "origin", "trunk")
    git(@work, "rev-parse", "HEAD").strip
  end
end
