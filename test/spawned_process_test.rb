# frozen_string_literal: true

require_relative("support/spawned_process")
require_relative("test_helper")

# Whether a test signals a child process only while it may still be the
# child, on a stand-in for Process that records what it is asked.
class SpawnedProcessTest < Minitest::Test
  parallelize_me!

  # A process that has one child, which ends once the test says so. The
  # system has no such child, and no process of that ID, after a wait reaps it.
  class Children
    attr_reader :signals

    def initialize
      @running = true
      @reaped = false
      @signals = []
    end

    def end_child
      @running = false
    end

    def wait2(pid, flags = 0)
      raise(Errno::ECHILD) if @reaped
      return if @running && flags == Process::WNOHANG

      @reaped = true
      [pid, :status]
    end

    def kill(signal, pid)
      @signals << [signal, pid]
      raise(Errno::ESRCH) if @reaped
    end
  end

  def child
    Children.new
  end

  def test_a_child_that_was_waited_for_gets_no_signal
    children = child
    process = SpawnedProcess.new(7, children)
    children.end_child
    process.wait
    process.stop
    process.signal(:INT)

    assert_empty(children.signals)
  end

  def test_a_child_that_a_look_found_ended_gets_no_signal
    children = child
    process = SpawnedProcess.new(7, children)
    children.end_child

    assert_equal(:status, process.status)
    process.stop

    assert_empty(children.signals)
  end

  def test_a_child_that_runs_gets_the_signal
    children = child
    SpawnedProcess.new(7, children).signal(:INT)

    assert_equal([[:INT, 7]], children.signals)
  end

  def test_stopping_a_child_that_runs_kills_it_and_waits_for_it
    children = child
    process = SpawnedProcess.new(7, children)

    assert_equal([:status, [[:KILL, 7]]], [process.stop, children.signals])
  end

  def test_a_child_that_the_system_no_longer_has_is_stopped_with_no_error
    children = child
    def children.kill(*)
      raise(Errno::ESRCH)
    end

    assert_nil(SpawnedProcess.new(7, children).stop)
  end
end
