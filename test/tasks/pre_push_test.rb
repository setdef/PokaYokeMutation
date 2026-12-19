# frozen_string_literal: true

require_relative("../../tasks/pre_push")
require_relative("../test_helper")

# Holds the pre-push hook's logic (tasks/pre_push.rb) to what it must do with
# the lines that git gives it: run the gate against the commit that each pushed
# branch replaces, refuse a push that the checkout doesn't match, and stop at
# the first command that fails.
class PrePushTest < Minitest::Test
  parallelize_me!

  ZEROS = "0" * 40
  HEAD = "a" * 40
  REPLACED = "b" * 40
  BUNDLE = "/gems"

  # Answers git's questions as a clean checkout of +head+ does, and records
  # the commands that it runs, failing those in +failing+.
  class FakeShell
    attr_reader :commands

    def initialize(head: HEAD, status: "", failing: [])
      @answers = { %w[git rev-parse HEAD] => head, %w[git status --porcelain] => status }
      @failing = failing
      @commands = []
    end

    def capture(*command) = @answers[command]

    def succeeds?(step)
      @commands << step
      @failing.none?(step.command)
    end
  end

  def test_a_push_to_trunk_installs_the_gems_and_runs_the_gate_against_the_commit_it_replaces
    shell = FakeShell.new
    status, = push("#{HEAD} #{HEAD} refs/heads/trunk #{REPLACED}\n", shell)

    assert_equal(0, status)
    assert_equal(
      [
        PrePush::Step.new(%w[bundle install], { BUNDLE_PATH: BUNDLE, BUNDLE_FROZEN: "true" }),
        PrePush::Step.new(["bundle", "exec", "rake", "gate:impact[#{REPLACED}]"], { BUNDLE_PATH: BUNDLE }),
      ],
      shell.commands
    )
  end

  def test_a_new_branch_runs_the_gate_against_the_trunk_of_the_remote
    shell = FakeShell.new
    push("#{HEAD} #{HEAD} refs/heads/topic #{ZEROS}\n", shell)

    assert_equal(["bundle", "exec", "rake", "gate:impact[origin/trunk]"], shell.commands.last.command)
  end

  def test_two_refs_that_replace_one_commit_run_the_gate_once
    shell = FakeShell.new
    push("#{HEAD} #{HEAD} refs/heads/trunk #{REPLACED}\n#{HEAD} #{HEAD} refs/heads/copy #{REPLACED}\n", shell)

    assert_equal(2, shell.commands.size)
  end

  def test_a_push_of_deletions_and_tags_runs_nothing
    shell = FakeShell.new
    status, = push("(delete) #{ZEROS} refs/heads/old #{REPLACED}\n#{HEAD} #{HEAD} refs/tags/v1 #{ZEROS}\n", shell)

    assert_equal(0, status)
    assert_empty(shell.commands)
  end

  def test_a_failing_command_refuses_the_push_and_stops_the_rest
    shell = FakeShell.new(failing: [%w[bundle install]])
    status, err = push("#{HEAD} #{HEAD} refs/heads/trunk #{REPLACED}\n", shell)

    assert_equal(1, status)
    assert_equal(1, shell.commands.size)
    assert_match(/bundle install failed, so the push is refused/, err)
  end

  def test_a_push_of_a_commit_that_is_not_checked_out_is_refused_before_anything_runs
    shell = FakeShell.new(head: REPLACED)
    status, err = push("#{HEAD} #{HEAD} refs/heads/trunk #{REPLACED}\n", shell)

    assert_equal(1, status)
    assert_empty(shell.commands)
    assert_match(/is checked out, and the gate reads the checkout/, err)
  end

  def test_a_checkout_with_changes_that_no_commit_holds_is_refused_before_anything_runs
    shell = FakeShell.new(status: " M lib/pym.rb\n")
    status, err = push("#{HEAD} #{HEAD} refs/heads/trunk #{REPLACED}\n", shell)

    assert_equal(1, status)
    assert_empty(shell.commands)
    assert_match(/changes that no commit holds/, err)
  end

  # The variables that git sets for a hook name its repository, and a command
  # that the hook starts in another repository would work in this one.
  def test_the_shell_gives_its_commands_the_environment_it_was_made_with
    environment = { GIT_DIR: nil, PRE_PUSH_TEST: "set" }.transform_keys(&:to_s)
    shell = PrePush::Shell.new(Dir.pwd, environment)

    assert_equal("set", shell.capture(*printing("PRE_PUSH_TEST")))
    assert_equal("unset", shell.capture(*printing("GIT_DIR")))
  end

  def test_the_shell_adds_the_variables_of_a_step_to_the_environment
    shell = PrePush::Shell.new(Dir.pwd, {})
    step = PrePush::Step.new([RbConfig.ruby, "-e", 'exit(ENV.fetch("EXTRA") == "1" ? 0 : 1)'], { EXTRA: "1" })

    assert(shell.succeeds?(step))
  end

  def test_the_shell_reports_a_failing_command_as_one
    shell = PrePush::Shell.new(Dir.pwd, {})

    refute(shell.succeeds?(PrePush::Step.new([RbConfig.ruby, "-e", "exit 1"], {})))
    assert_nil(shell.capture(RbConfig.ruby, "-e", "exit 1"))
  end

  # Git sets GIT_DIR for the hook, so the process of this test starts as git
  # starts the hook, with it set.
  def test_the_shell_of_the_hook_unsets_the_variables_that_git_names_for_a_repository
    script = File.expand_path("../../tasks/pre_push.rb", __dir__)
    program = "require #{script.inspect}; print PrePush::Shell.outside_repository(Dir.pwd).capture(" \
      "RbConfig.ruby, '-e', 'print ENV.fetch(%q(GIT_DIR), %q(unset))')"
    out, = Open3.capture2({ GIT_DIR: Dir.pwd }.transform_keys(&:to_s), RbConfig.ruby, "-e", program)

    assert_equal("unset", out)
  end

  private def printing(name) = [RbConfig.ruby, "-e", "print ENV.fetch(#{name.inspect}, 'unset')"]

  private def push(lines, shell)
    err = StringIO.new
    status = PrePush.new(remote: "origin", input: StringIO.new(lines), err:, shell:, bundle_path: BUNDLE).run
    [status, err.string]
  end

  private_constant(:ZEROS, :HEAD, :REPLACED, :BUNDLE, :FakeShell)
end
