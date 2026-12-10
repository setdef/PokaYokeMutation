# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")

# Checks that the narrow run names to RuboCop the changed files that RuboCop
# inspects in the whole gate, and no others.
class GateImpactLintedTest < Minitest::Test
  parallelize_me!

  # A stand-in for RuboCop's list of the files it inspects, which leaves out
  # an issue file, since RuboCop skips a folder whose name starts with a dot,
  # and a deleted file.
  def targets(commands = [])
    lambda do |command|
      commands << command
      "docs/new.md\ndocs/guide.md\nlib/a.rb\n"
    end
  end

  def linted(*changed, run: targets)
    GateImpact.new(changed, "0123abc").linted(run)
  end

  def test_rubocop_gets_each_changed_file_that_it_inspects_in_the_whole_gate
    assert_equal(
      %w[docs/new.md docs/guide.md],
      linted("docs/new.md", ".issues/0084-a-question.md", "docs/gone.md", "docs/guide.md")
    )
  end

  def test_rubocop_gets_nothing_for_an_issue_file_alone
    assert_empty(linted(".issues/0084-a-question.md"))
  end

  def test_rubocop_lists_the_files_it_inspects_when_it_is_named_none
    commands = []
    linted("docs/guide.md", run: targets(commands))

    assert_equal([%w[bundle exec rubocop --list-target-files]], commands)
  end
end
