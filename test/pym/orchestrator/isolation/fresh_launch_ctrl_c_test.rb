# frozen_string_literal: true

require_relative("../../../fixtures/pym_paths")
require_relative("../../../support/child_processes")
require_relative("../../../support/locked_gems")
require "bundler"
require "rbconfig"
require "tmpdir"

# What a Ctrl-C at the terminal reaches when `pym verify` has started a fresh
# process for a red rabbit test: the orchestrator alone, which ends that
# process itself. A Ctrl-C that reached that process would raise `Interrupt`
# in the project's code and run its `ensure` clauses with the red rabbit
# active, which ending the process with KILL exists to prevent. On
# Windows a Ctrl-C reaches every process on the console, except those that
# started a process group of their own.
#
# This class runs serially because its tests send a Ctrl-C, which on Windows reaches every process on the console.
class FreshLaunchCtrlCTest < Minitest::Test
  include ChildProcesses

  HOST = File.expand_path("../../../fixtures/console_ctrl_c/host.rb", __dir__)
  SECONDS = 120
  private_constant(:HOST, :SECONDS)

  def setup
    @directory = Dir.mktmpdir("pym-ctrl-c-test-")
    # On a system with process groups the host leads one, so that the
    # Ctrl-C it sends to its group stays out of the test. On Windows it
    # makes a console of its own.
    options = Process.respond_to?(:setpgid) ? { pgroup: true } : {}
    # Outside the bundle, which holds no Fiddle: Ruby 4.0 ships it as a
    # bundled gem, and the host calls the Windows console API through it. The
    # unbundled environment is all of it, so it leaves out what the bundle
    # added, and the spawn drops what the bundle added to this process's.
    environment = Bundler.unbundled_env.merge(LockedGems.environment)
    @host = Process.spawn(environment, *PymPaths::RUBY, HOST, @directory, unsetenv_others: true, **options)
  end

  def teardown
    File.write(File.join(@directory, "settled"), "")
    kill_and_reap(@host) unless ended_within?(@host, SECONDS)
    FileUtils.remove_entry(@directory, true)
  end

  def ending(name)
    path = File.join(@directory, "ended-#{name}")
    (Polling.within?(SECONDS) { File.exist?(path) }) ? File.read(path) : nil
  end

  def test_a_ctrl_c_at_the_terminal_reaches_a_bystander_and_not_a_fresh_runs_process
    assert_equal("INT", ending("bystander"), "The Ctrl-C reached no process on the terminal.")
    # A process that the Ctrl-C reached ended by it. One that ended on its
    # own did so after the Ctrl-C had done all it would do there.
    assert_equal("exit 0", ending("run"), "The Ctrl-C reached the fresh run's process.")
  end
end
