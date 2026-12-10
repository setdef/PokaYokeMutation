# frozen_string_literal: true

require_relative("../../../fixtures/pym_paths")
require_relative("../../../support/locked_gems")
require_relative("../../../test_helper")
require "tmpdir"

# A KILL of the process that starts a run's process, the moment that process
# has started, as a KILL of `pym` can land: nothing of the run outlives
# it. A stand-in for Process starts the run's process, which starts a child
# of its own, and then sends KILL to the process that called it, before the
# launch gets back the process's ID. Both hold the pipe of their standard
# output, which ends once both have ended. On Windows the starting process
# joins a job of its own, as the orchestrator does.
class KillDuringStartTest < Minitest::Test
  parallelize_me!

  FORKS = Process.respond_to?(:fork)
  STARTER = File.expand_path("../../../fixtures/kill_during_start/starter.rb", __dir__)
  private_constant(:FORKS, :STARTER)

  def test_a_kill_of_the_process_that_starts_a_fresh_process_ends_the_process_and_what_it_started
    started, ended = killed_after_the_start("fresh")

    assert(started, "The run's process never started its child.")
    assert(ended, "The run's process or its child outlived the KILL.")
  end

  # Where Ruby has no fork, the run's process is a fresh one, as it is there.
  def test_a_kill_of_the_process_that_forks_a_child_for_a_run_ends_the_child_and_what_it_started
    started, ended = killed_after_the_start(FORKS ? "forked" : "fresh")

    assert(started, "The run's child never started a child of its own.")
    assert(ended, "The run's child or its own child outlived the KILL.")
  end

  private def killed_after_the_start(mode)
    Dir.mktmpdir("pym-kill-during-start-") do |folder|
      marker = File.join(folder, "started")
      reader = killed_starter(folder, marker, mode)
      ended = ended?(reader)
      [File.exist?(marker), ended]
    ensure
      reader&.close
      end_left(marker) unless ended
    end
  end

  # The pipe of the standard output of what the starter started, once the
  # starter has ended.
  private def killed_starter(folder, marker, mode)
    reader, writer = IO.pipe
    command = [*PymPaths::LEAN_RUBY, STARTER, marker, mode]
    starter = Process.spawn(LockedGems.environment, *command, chdir: folder, out: writer)
    writer.close
    await(starter, reader)
    reader
  end

  # A wait that ends early, as the test's time limit ends it, ends the
  # starter, which would otherwise keep waiting for a marker that the run's
  # process never writes. Only a starter that hasn't been reaped is ended,
  # because its ID is still its own.
  private def await(starter, reader)
    ended = false
    Process.wait(starter)
    ended = true
  ensure
    unless ended
      reader.close
      end_starter(starter)
    end
  end

  private def end_starter(starter)
    Process.kill(:KILL, starter)
    Process.wait(starter)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  end

  # The pipe ends once nothing of the run holds it.
  private def ended?(reader)
    reader.wait_readable(20) ? reader.read_nonblock(1, exception: false).nil? : false
  end

  # Only the processes that this test's own program started, by their IDs,
  # and only while they still hold the pipe, so their IDs are still theirs.
  private def end_left(marker)
    return unless marker && File.exist?(marker)

    File.read(marker).split.each do |pid|
      Process.kill(:KILL, Integer(pid))
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end
  end
end
