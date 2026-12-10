# frozen_string_literal: true

require_relative("../test_helper")

# A child process that a test started, which no signal reaches once the test
# has reaped it. The system may give a reaped process's ID to another process
# that a signal to the old ID would then reach, so the test learns that the
# child ended only through this object, which remembers it.
class SpawnedProcess
  # The child's process ID, which a test passes to the program under test.
  attr_reader :pid

  def initialize(pid, process = Process)
    @pid = pid
    @process = process
    @status = nil
  end

  # The child's status once it has ended, or nil while it runs.
  def status
    @status ||= @process.wait2(@pid, Process::WNOHANG)&.last
  end

  # Waits for the child to end and gives its status.
  def wait
    @status || reap
  end

  # Signals the child, unless it has ended and been reaped.
  def signal(name)
    @process.kill(name, @pid) unless @status
  end

  # Ends the child and waits for it, unless it has ended and been reaped.
  def stop
    signal(:KILL)
    wait
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  end

  private def reap
    @status = @process.wait2(@pid).last
  end
end
