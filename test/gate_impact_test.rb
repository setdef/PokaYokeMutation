# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")
require_relative("../tasks/markdown_readers")

# Checks which of the gate's checks a change can reach, from the files that
# differ from a tree that passed the gate.
class GateImpactTest < Minitest::Test
  parallelize_me!

  GREEN = "0123abc"
  ANSWERS = { "rev-parse": "fedcba9\n", diff: "docs/a.md\0lib/b.rb\0", "ls-files": "notes.md\0" }.freeze
  COMMANDS = [
    %w[git rev-parse --verify --end-of-options origin/trunk^{commit}],
    %w[git diff --name-only --no-renames -z fedcba9 --],
    %w[git ls-files --others --exclude-standard -z],
    %w[git diff --name-only --no-renames --diff-filter=M -z fedcba9 -- *.rbs],
  ].freeze
  private_constant(:GREEN, :ANSWERS, :COMMANDS)

  def impact(*changed)
    GateImpact.new(changed, GREEN)
  end

  # A stand-in for git that records each command and answers it from
  # ANSWERS, with no signature edited.
  def git(commands)
    lambda do |command|
      commands << command
      command.include?("--diff-filter=M") ? "" : ANSWERS[command[1].to_sym].to_s
    end
  end

  def test_a_ruby_file_reaches_the_whole_gate
    assert_predicate(impact("docs/guide.md", "lib/a.rb"), :whole?)
  end

  def test_a_change_to_the_task_reaches_the_whole_gate
    assert_predicate(impact("tasks/gate.rake"), :whole?)
  end

  def test_a_change_to_the_list_of_readers_reaches_the_whole_gate
    assert_predicate(impact("tasks/markdown_readers.rb"), :whole?)
  end

  def test_a_markdown_file_that_a_check_reads_reaches_the_whole_gate
    assert_predicate(impact("docs/guide.md", "docs/reference/pym-config-kdl.md"), :whole?)
  end

  def test_markdown_in_a_folder_that_a_check_reads_whole_reaches_the_whole_gate
    assert_predicate(impact("test/fixtures/sample_project/NOTES.md"), :whole?)
  end

  def test_markdown_that_no_check_but_rubocop_and_reuse_reads_does_not_reach_the_whole_gate
    refute_predicate(impact("docs/guide.md", "README.ja.md"), :whole?)
  end

  def test_a_file_with_another_markdown_extension_reaches_the_whole_gate
    assert_predicate(impact("docs/guide.markdown"), :whole?)
  end

  def test_no_change_does_not_reach_the_whole_gate
    refute_predicate(impact, :whole?)
  end

  def test_a_changed_markdown_file_reaches_the_test_that_keeps_the_list_of_readers_true
    assert_equal(%w[test/markdown_readers_test.rb], impact("docs/guide.md").tests)
  end

  def test_a_deleted_markdown_file_reaches_that_test_too
    assert_equal(%w[test/markdown_readers_test.rb], impact("docs/gone.md").tests)
  end

  def test_that_test_runs_once_for_any_number_of_markdown_files
    assert_equal(%w[test/markdown_readers_test.rb], impact("docs/a.md", "docs/b.md", "README.ja.md").tests)
  end

  def test_no_change_reaches_no_test
    assert_empty(impact.tests)
  end

  def test_the_test_that_keeps_the_list_of_readers_true_is_a_file_of_the_repository
    assert_path_exists(File.expand_path("../#{impact('docs/guide.md').tests.first}", __dir__))
  end

  def test_the_whole_gate_names_a_file_that_reaches_it
    assert_equal(
      "gate:impact: lib/a.rb differs from 0123abc, and checks besides RuboCop, the REUSE tool, and the link check " \
        "read it, so the whole gate runs.",
      impact("docs/guide.md", "lib/a.rb").to_s
    )
  end

  def test_markdown_alone_names_the_files_and_what_runs
    assert_equal(
      "gate:impact: every file that differs from 0123abc is Markdown that only RuboCop, the REUSE tool, and the " \
        "link check read (docs/b.md, docs/a.md), so only RuboCop, the REUSE tool, and the link check run, with " \
        "test/markdown_readers_test.rb, which keeps the list of what reads those files true, and the other " \
        "checks' results at 0123abc hold.",
      impact("docs/b.md", "docs/a.md").to_s
    )
  end

  def test_no_change_names_no_test
    assert_equal(
      "gate:impact: every file that differs from 0123abc is Markdown that only RuboCop, the REUSE tool, and the " \
        "link check read (), so only RuboCop, the REUSE tool, and the link check run, and the other checks' " \
        "results at 0123abc hold.",
      impact.to_s
    )
  end

  def test_the_changed_files_are_the_tracked_ones_that_differ_and_the_untracked_ones
    found = GateImpact.since("origin/trunk", git([]))

    assert_equal(["fedcba9", %w[docs/a.md lib/b.rb notes.md]], [found.green, found.changed])
  end

  def test_git_finds_the_commit_and_compares_its_tree_with_renames_off
    commands = []
    GateImpact.since("origin/trunk", git(commands))

    assert_equal(COMMANDS, commands)
  end

  def test_gate_impact_runs_the_three_checks_that_read_every_markdown_file
    every = MarkdownReaders::CHECKS.filter_map { |check, reads| check if reads == :every }

    assert_equal(%i[rubocop reuse:lint docs:links], every, "tasks/gate.rake runs these alone on Markdown")
  end
end
