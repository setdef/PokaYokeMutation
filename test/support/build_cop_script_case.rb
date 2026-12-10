# frozen_string_literal: true

require_relative "build_cop_script_run"
require_relative "scratch_clone"

# Helpers for the tests of .github/scripts/build-cop.sh, which run it as a
# subprocess in a clone of an origin on this computer, with the task that says
# what to do replaced by a file that says what it is told to, and gh by one
# that writes down what it was asked. Nothing reaches the network.
module BuildCopScriptCase
  include ScratchClone
  include BuildCopScriptRun

  WITH_DISPATCH = "name: CI\non:\n  push:\n    branches: [trunk]\n  workflow_dispatch:\n"
  WITHOUT_DISPATCH = "name: CI\non:\n  push:\n    branches: [trunk]\n"
  WITH_PUSH = "name: CI\non:\n  push:\n    branches: [trunk, \"bisect/**\"]\n"
  WITH_PUSH_AND_DISPATCH = "#{WITH_PUSH}  workflow_dispatch:\n".freeze
  LIST_ONCE = { BUILD_COP_LIST_TRIES: "1", BUILD_COP_LIST_PAUSE: "0" }.freeze
  private_constant(:WITH_DISPATCH, :WITHOUT_DISPATCH, :WITH_PUSH, :WITH_PUSH_AND_DISPATCH, :LIST_ONCE)

  # Each test has a folder pair of its own and gives the script its environment
  # as the child's, so the tests run side by side.
  def self.included(test_class)
    test_class.parallelize_me!
  end

  def setup
    super
    FileUtils.mkdir_p(File.join(@work, "tasks"))
    install_fake_gh
  end

  def cop(commit, action, env = {})
    out, status = run_script(commit, action, env)

    assert_predicate(status, :success?, out)
    out
  end

  def failing_cop(commit, action, env = {})
    out, status = run_script(commit, action, env)

    refute_predicate(status, :success?, out)
    out
  end

  def cop_bisecting(commit, env = {})
    cop(commit, "bisect", LIST_ONCE.merge(env))
  end

  def failing_bisect(commit, env = {})
    failing_cop(commit, "bisect", LIST_ONCE.merge(env))
  end

  def bisect_commit(workflow)
    pushed_commit("feat: to bisect", ".github/workflows/ci.yml", workflow)
  end

  def pushed_commit(subject, path = "bad.txt", text = "bad\n")
    bad = commit(subject, path, text)
    git(@work, "push", "--quiet", "origin", "trunk")
    bad
  end

  # A commit pushed to trunk that undoes +commit+, as git's own revert does,
  # with +message+, which a person may have edited.
  def pushed_revert(commit, message = "revert: it\n\nThis reverts commit #{commit}.")
    git(@work, "revert", "--no-commit", commit)
    git(@work, "commit", "--quiet", "-m", message)
    git(@work, "push", "--quiet", "origin", "trunk")
    git(@work, "rev-parse", "HEAD").strip
  end

  def reverts_seen
    File.read(File.join(@dir, "reverts.seen"))
  end

  def commits_seen
    File.read(File.join(@dir, "commits.seen"))
  end

  def gh_log
    path = File.join(@dir, "gh.log")
    File.exist?(path) ? File.read(path) : ""
  end

  def token_seen
    File.read(File.join(@dir, "token.seen"))
  end

  def environments
    %w[task.env gh.env git.env].map { |name| File.read(File.join(@dir, name)) }
  end

  # The token that gh logged in with for each call whose arguments start with
  # +command+, in order.
  def gh_logins(command)
    path = File.join(@dir, "gh.logins")
    lines = File.exist?(path) ? File.readlines(path, chomp: true) : []
    lines.filter_map { |line| line.split(" => ").last if line.start_with?(command) }
  end

  def gh_hosts
    File.read(File.join(@dir, "gh.hosts"))
  end

  def git_log
    File.read(File.join(@dir, "git.log"))
  end

  def sleeps
    path = File.join(@dir, "sleep.log")
    File.exist?(path) ? File.readlines(path, chomp: true) : []
  end

  def origin_branches
    git(@dir, "--git-dir", @origin, "branch", "--list", "bisect/*")
  end

  def failing_cop_with_task(source, env = {})
    out, status = run_task(source, env)

    refute_predicate(status, :success?, out)
    out
  end

  private def run_script(commit, action, env)
    run_task(task_saying(commit, action), env)
  end
end
