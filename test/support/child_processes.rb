# frozen_string_literal: true

require_relative("../fixtures/polling")
require_relative("../test_helper")

# What a test asks of the child processes that it, or the code under test,
# started.
module ChildProcesses
  # Whether the child process +pid+ has not ended, by what Ruby has learned
  # of it. Process.kill(0, pid) asks the system instead, and on Windows it
  # now and then finds a process that Ruby has already waited for.
  def running?(pid)
    Process.wait(pid, Process::WNOHANG).nil?
  rescue Errno::ECHILD
    false
  end

  def ended_within?(pid, seconds)
    Polling.within?(seconds) { Process.wait(pid, Process::WNOHANG) }
  end

  # Whether the process that holds a lock on the file +path+.lock has ended.
  # A process holds the lock while it runs, and every system lets it go as the
  # process ends, so a lock that can be taken tells that its process ended. On
  # Windows, signal 0 reaches a process that ended for as long as anything
  # holds it open.
  def ended_by_lock?(path)
    File.open("#{path}.lock") { |lock| lock.flock(File::LOCK_EX | File::LOCK_NB) }
  end

  def kill_and_reap(pid)
    Process.kill(:KILL, pid)
    Process.wait(pid)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  end

  # The processes that the system lists, each as its process ID, its
  # parent's, whether it is running, and its command line. A process that has
  # ended and waits for its parent to reap it isn't running. Only on systems
  # with ps, which a test of a process that another process started needs:
  # Ruby can wait only for its own children, so running? finds no process
  # that a child started.
  def listed_processes
    IO.popen(%w[ps -A -o pid=,ppid=,stat=,command=], &:readlines).map do |line|
      pid, parent, state, command = line.strip.split(/\s+/, 4)
      { pid: Integer(pid), parent: Integer(parent), running: !state.start_with?("Z"), command: }
    end
  end

  def listed_running?(pid)
    listed_processes.any? { |process| process[:pid] == pid && process[:running] }
  end
end
