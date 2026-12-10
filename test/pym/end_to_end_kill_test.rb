# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../support/child_processes")
require_relative("../support/folder_removal")
require_relative("../support/locked_gems")
require_relative("../support/run_progress")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, without fork, on the project in
# test/fixtures/locking_project, and ends it with KILL, which gives it no
# chance to end anything itself, while one red rabbit test's process runs its
# poka-yoke, which has started a process of its own, and another process
# started ahead of its red rabbit test waits for its release. Every process
# of the project's holds a lock on a file of its own, which the system lets go
# as the process ends, so the test sees which of them still run, whoever
# started them. Where the system has fork, Ruby is made to answer as it does
# on Windows, so each system runs the runtime red rabbits' tests in processes
# started ahead. That a KILL of the gem's launcher ends the app is
# LauncherTest's.
class EndToEndKillTest < Minitest::Test
  include ChildProcesses
  include WholeRuns

  parallelize_me!

  REQUIRES = Process.respond_to?(:fork) ? ["-r", WITHOUT_FORK] : []
  COMMAND = [*PymPaths::RUBY, *REQUIRES, PymPaths::PROGRAM, "verify", *RunLimits::CONCURRENCY].freeze
  # How many processes hold a lock at once: the run's process, the process that
  # its test started, and the process that waits for its run. The wait for them
  # has the bound of the run's progress (see RunProgress).
  HOLDERS = 3
  private_constant(:REQUIRES, :COMMAND, :HOLDERS)

  def test_a_kill_of_the_command_ends_every_process_that_its_runs_started
    ended = kill_in_copy { |temporary| LockedGems.unbundled([command_environment(temporary), *COMMAND]) }

    assert(ended, "A process of the run still runs.")
  end

  private def kill_in_copy
    FolderRemoval.temporary("pym-end-to-end-temporary-") do |temporary|
      in_copy("locking_project") do |root|
        locks = File.join(root, "locks")
        killed([root, temporary], locks, yield(temporary))
      ensure
        end_left(locks) if locks
      end
    end
  end

  private def killed(folders, locks, command)
    root = folders.first
    Dir.mkdir(locks)
    pid = Process.spawn(*command, chdir: root, out: File::NULL, err: File::NULL)
    TimeBound.unbounded { held_by_the_run(folders, locks) }
    kill_and_reap(pid)
    Polling.within(RunLimits::ENDING_SECONDS) { held(locks).empty? && left_alone?(root) }
  ensure
    kill_and_reap(pid) if pid
  end

  # Whether no process works in +root+ any more. Windows refuses to rename a
  # folder that a running process has as its working folder, as `pym`
  # and each process it starts for the project have.
  private def left_alone?(root)
    moved = "#{root}-moved"
    File.rename(root, moved)
    File.rename(moved, root)
    true
  rescue SystemCallError
    false
  end

  private def held_by_the_run(folders, locks)
    root = folders.first
    RunProgress.progressing(
      folders,
      "The run never had #{HOLDERS} processes running at once.",
      seen: -> { holders_seen(root, locks) }
    ) { File.exist?(File.join(root, "running")) && held(locks).size >= HOLDERS }
  end

  # What the wait for the run's processes saw when it gave up: whether the
  # run had begun its test, and which processes held a lock.
  private def holders_seen(root, locks)
    running = File.exist?(File.join(root, "running")) ? "had" : "had not"
    names = held(locks)
    "The run #{running} begun its test. #{names.size} of #{HOLDERS} processes held a lock: #{names.join(', ')}."
  end

  private def held(locks)
    Dir.children(locks).reject do |name|
      File.open(File.join(locks, name)) { |file| file.flock(File::LOCK_EX | File::LOCK_NB) }
    end
  end

  # Kills each process that still holds its lock, so that a test that fails
  # leaves nothing running in the copy, which it deletes.
  private def end_left(locks)
    held(locks).each do |name|
      Process.kill(:KILL, Integer(name))
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end
  end
end
