# frozen_string_literal: true

require_relative("test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../tasks/gate_impact")

# Checks which of the gate's checks a change to signatures can reach: only
# those that read comment lines, when the signatures' comment lines alone
# differ, and the whole gate otherwise.
class GateImpactSignaturesTest < Minitest::Test
  parallelize_me!

  GREEN = "0123abc"
  BEFORE = "module A\n  # Says hello.\n  def hello: () -> String\nend\n"
  private_constant(:GREEN, :BEFORE)

  def impact(changed, commented)
    GateImpact.new(changed, GREEN, commented)
  end

  # A stand-in for git that records each command, gives BEFORE as each
  # signature at the commit, and lists +edited+ as the files that it edited.
  def git(commands, edited)
    lambda do |command|
      commands << command
      case command[1]
      when "rev-parse" then "fedcba9\n"
      when "show" then BEFORE
      when "diff" then edited.map { |path| "#{path}\0" }
        .join
      else ""
      end
    end
  end

  def since(after, edited: %w[sig/a.rbs], commands: [])
    GateImpact.since("origin/trunk", git(commands, edited), -> (_path) { after })
  end

  def test_a_signature_whose_comment_lines_alone_differ_does_not_reach_the_whole_gate
    refute_predicate(impact(%w[sig/a.rbs docs/guide.md], %w[sig/a.rbs]), :whole?)
  end

  def test_a_signature_whose_declarations_differ_reaches_the_whole_gate
    assert_predicate(impact(%w[sig/a.rbs sig/b.rbs], %w[sig/a.rbs]), :whole?)
  end

  def test_a_comment_line_runs_the_checks_that_read_comment_lines
    assert_equal(%w[reuse:lint docs:links rdoc:coverage], impact(%w[sig/a.rbs], %w[sig/a.rbs]).checks)
  end

  def test_markdown_alone_runs_the_reuse_tool_and_the_link_check_besides_rubocop
    assert_equal(%w[reuse:lint docs:links], impact(%w[docs/guide.md], []).checks)
  end

  def test_a_comment_line_runs_the_test_that_keeps_the_list_of_its_readers_true
    assert_equal(%w[test/signature_readers_test.rb], impact(%w[sig/a.rbs], %w[sig/a.rbs]).tests)
  end

  def test_markdown_and_a_comment_line_run_both_tests
    assert_equal(
      %w[test/markdown_readers_test.rb test/signature_readers_test.rb],
      impact(%w[docs/guide.md sig/a.rbs], %w[sig/a.rbs]).tests
    )
  end

  def test_the_narrow_run_names_the_files_and_what_runs
    assert_equal(
      "gate:impact: every file that differs from 0123abc is Markdown that only RuboCop, the REUSE tool, and the " \
        "link check read, or a signature whose comment lines alone differ (docs/guide.md, sig/a.rbs), so only " \
        "RuboCop, the REUSE tool, the link check, and rdoc:coverage run, with test/markdown_readers_test.rb and " \
        "test/signature_readers_test.rb, which keep the lists of what reads those files true, and the other " \
        "checks' results at 0123abc hold.",
      impact(%w[docs/guide.md sig/a.rbs], %w[sig/a.rbs]).to_s
    )
  end

  def test_a_signature_alone_names_no_markdown
    assert_equal(
      "gate:impact: every file that differs from 0123abc is a signature whose comment lines alone differ " \
        "(sig/a.rbs), so only RuboCop, the REUSE tool, the link check, and rdoc:coverage run, with " \
        "test/signature_readers_test.rb, which keeps the list of what reads those files true, and the other " \
        "checks' results at 0123abc hold.",
      impact(%w[sig/a.rbs], %w[sig/a.rbs]).to_s
    )
  end

  def test_an_edited_comment_line_is_found_from_the_signature_at_the_commit_and_now
    found = since(BEFORE.sub("Says hello.", "Returns a greeting."))

    assert_equal([%w[sig/a.rbs], %w[sig/a.rbs]], [found.changed, found.commented])
  end

  def test_an_edited_declaration_is_not_a_comment_line
    assert_empty(since(BEFORE.sub("String", "Symbol")).commented)
  end

  def test_git_lists_the_edited_signatures_and_gives_each_one_at_the_commit
    commands = []
    since(BEFORE, commands:)

    assert_equal(
      [
        %w[git diff --name-only --no-renames --diff-filter=M -z fedcba9 -- *.rbs],
        %w[git show fedcba9:sig/a.rbs],
      ],
      commands.drop(3)
    )
  end
end
