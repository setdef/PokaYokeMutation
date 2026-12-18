# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/process_group"

module PokaYokeMutation
  # How the orchestrator starts a process in a group whose keeper starts
  # first, with a stand-in for Process and the way of a system with groups,
  # on every system.
  class ChildProcessStartTest < Minitest::Test
    ChildProcess = SharedKernel::Generic::Processes::ChildProcess
    private_constant(:ChildProcess)

    parallelize_me!

    include IsolationStandIns

    GROUPED = SharedKernel::Generic::Processes::ProcessGroup::Grouped
    private_constant(:GROUPED)

    # The keeper starts before the process, so the process is never without
    # one, and the process joins the keeper's group.
    def test_a_process_starts_in_the_group_of_a_keeper_that_started_first
      process = FakeProcess.new
      child = ChildProcess.started({}, SharedKernel::Generic::Processes::Host.new(process:, system: GROUPED)) do |group|
        process.spawn("ruby", group.spawn_options)
      end

      assert_equal([%i[spawn keeper], [:spawn, "ruby", { pgroup: FakeProcess::KEEPER }]], process.calls)
      assert_equal(FakeProcess::PID, child.pid)
    end

    def test_a_start_that_fails_kills_the_group_and_reaps_its_keeper
      process = FakeProcess.new

      assert_raises(Errno::ENOENT) do
        ChildProcess.started({}, SharedKernel::Generic::Processes::Host.new(process:, system: GROUPED)) { raise(Errno::ENOENT, "ruby") }
      end
      assert_equal(
        [%i[spawn keeper], [:kill, :KILL, -FakeProcess::KEEPER], [:wait2, FakeProcess::KEEPER]],
        process.calls
      )
    end

    # Where the system has no groups, the process starts in a group of its own
    # that a Ctrl-C at the console doesn't reach, and a job of its own takes
    # it as soon as it has started.
    def test_a_process_on_a_system_without_groups_starts_in_a_group_of_its_own_and_a_job_takes_it
      process = FakeProcess.new
      ChildProcess.started(
        {},
        SharedKernel::Generic::Processes::Host.new(process:, system: FakeJobs.new(process))
      ) do |group|
        process.spawn("ruby", group.spawn_options)
      end

      assert_equal([*keeping_a_job, [:spawn, "ruby", { new_pgroup: true }], *taking(FakeProcess::PID)], process.calls)
    end

    # A process that its job can't take ends by its own ID, and is reaped,
    # before the job closes.
    def test_a_process_that_its_job_refuses_is_killed_and_reaped_and_the_job_ended
      process = FakeProcess.new

      assert_raises(SharedKernel::Generic::Processes::Job::Refused) do
        ChildProcess.started(
          {},
          SharedKernel::Generic::Processes::Host.new(process:, system: FakeJobs.new(process, assign_process: 0))
        ) do
          FakeProcess::PID
        end
      end
      assert_equal([*keeping_a_job, *refusing, *ending], process.calls)
    end

    def test_a_refused_process_that_has_ended_already_is_no_further_error
      process = FakeProcess.new(kill_error: Errno::ESRCH)

      assert_raises(SharedKernel::Generic::Processes::Job::Refused) do
        ChildProcess.started(
          {},
          SharedKernel::Generic::Processes::Host.new(process:, system: FakeJobs.new(process, assign_process: 0))
        ) do
          FakeProcess::PID
        end
      end
      assert_equal([[:terminate, FakeWindows::JOB], [:close, FakeWindows::JOB]], process.calls.last(2))
    end

    private def refusing
      handle = FakeWindows::HANDLE
      [*taking(FakeProcess::PID).first(3), [:ended, handle, 1000], [:close, handle]]
    end

    private def ending
      [[:kill, :KILL, FakeProcess::PID], [:wait2, FakeProcess::PID], [:terminate, FakeWindows::JOB], [:close, FakeWindows::JOB]]
    end

    private def keeping_a_job
      [[:create_job], [:kill_on_close, FakeWindows::JOB]]
    end

    private def taking(pid)
      handle = FakeWindows::HANDLE
      [[:open_process, pid], [:process_id, handle], [:assign_process, FakeWindows::JOB, handle], [:close, handle]]
    end
  end
end
