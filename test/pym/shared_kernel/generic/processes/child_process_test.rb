# frozen_string_literal: true

require_relative("../../../../fixtures/lean_ruby")
require_relative("../../../../support/isolation_stand_ins")
require_relative("../../../../support/locked_gems")
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/process_group"

module PokaYokeMutation
  # How the orchestrator holds a process it started and reaps itself, with no
  # thread: it asks without waiting whether the process still runs, ends it
  # when told to, and never kills the process itself once it has been reaped.
  class ChildProcessTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    GROUPED = !SharedKernel::Generic::Processes::ProcessGroup::SYSTEM.is_a?(SharedKernel::Generic::Processes::ProcessGroup::JobHeld)
    private_constant(:GROUPED)

    # macOS refuses to signal a group whose only members wait to be reaped, with
    # EPERM, and such a group still has its ID.
    def group?(id)
      return false unless GROUPED

      Process.kill(0, -Integer(id))
      true
    rescue Errno::EPERM
      true
    rescue Errno::ESRCH
      false
    end

    def test_a_reaped_process_keeps_its_groups_id_until_what_it_left_is_killed
      # Started here, so that no stand-in keeps its group too.
      group = nil
      child = SharedKernel::Generic::Processes::ChildProcess.started({}) do |kept|
        group = kept.id
        Process.spawn(LockedGems.environment, *LeanRuby::COMMAND, "-e", "exit!(0)", **kept.spawn_options)
      end
      child.status
      held = group?(group)
      child.kill_rest

      assert_equal([GROUPED, false], [held, group?(group)])
    end

    def test_what_a_reaped_process_left_is_killed_once
      process = FakeProcess.new
      child = fake_child(process)
      child.status
      2.times { child.kill_rest }

      assert_equal([*holding, [:wait2, FakeProcess::PID], *rest_killed], process.calls)
    end

    def test_ending_a_process_that_runs_kills_its_group_and_reaps_the_groups_keeper
      process = Ending.new(2)
      fake_child(process).end_now

      assert_equal([*holding, *killing, [:wait2, FakeProcess::PID], *keeper_reaped], process.calls)
    end

    def test_a_process_that_runs_is_running_until_it_is_ended_and_then_reaped
      child, reader = scripted_child("sleep")
      running = child.running?
      child.end_now

      assert_equal([true, false, true], [running, child.running?, child.reaped?])
      assert_raises(Errno::ECHILD) { Process.wait(child.pid) }
    ensure
      reader&.close
    end

    def test_a_process_that_ended_is_reaped_and_left_alone_by_end_now
      process = FakeProcess.new
      child = fake_child(process)
      child.end_now
      reaping = [:wait2, FakeProcess::PID, Process::WNOHANG]

      assert_equal([[*holding, reaping], 0], [process.calls, child.status.exitstatus])
    end

    def test_stopping_a_process_that_ended_kills_only_what_it_left_in_its_group
      process = FakeProcess.new
      fake_child(process).stop

      assert_equal([*holding, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed], process.calls)
    end

    def test_stopping_a_process_that_runs_kills_it_and_reaps_it
      child, reader = scripted_child("sleep")
      pid = child.pid

      assert_nil(child.stop)
      assert_predicate(child, :reaped?)
      assert_raises(Errno::ECHILD) { Process.wait(pid) }
    ensure
      reader&.close
    end

    def test_the_status_of_a_process_not_yet_reaped_waits_until_it_ends
      child, reader = scripted_child("exit!(3)")

      assert_equal([3, true], [child.status.exitstatus, child.reaped?])
    ensure
      reader&.close
    end

    # A process that the system lets be reaped only from its +ends_at+'th
    # ask on, as an ending process can be for a moment after its pipe ended.
    class Ending < FakeProcess
      def initialize(ends_at)
        super()
        @asks = 0
        @ends_at = ends_at
      end

      def wait2(pid, *flags)
        @asks += 1
        super if @asks >= @ends_at
      end
    end
    private_constant(:Ending)

    def test_a_reap_with_a_moment_asks_again_until_the_process_can_be_reaped
      child = fake_child(Ending.new(3))
      child.reap(30)

      assert_predicate(child, :reaped?)
    end

    def test_a_reap_with_a_moment_gives_up_when_the_moment_is_over
      child = fake_child(Ending.new(Float::INFINITY))
      child.reap(0.001)

      refute_predicate(child, :reaped?)
    end

    def test_a_reap_without_a_moment_asks_once
      process = Ending.new(2)
      child = fake_child(process)
      child.reap

      assert_equal([false, holding], [child.reaped?, process.calls])
    end
  end
end
