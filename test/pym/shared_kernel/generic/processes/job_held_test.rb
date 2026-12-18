# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/job_objects"
require "pym/shared_kernel/generic/processes/kept_group"

module PokaYokeMutation
  # How a job holds each process on the system without process groups,
  # Windows, with a stand-in for Windows' job object functions, on every
  # system. ChildProcessTreeTest ends a real process's tree on each system.
  class JobHeldTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    JOB_HELD = SharedKernel::Generic::Processes::ProcessGroup::JobHeld
    private_constant(:JOB_HELD)

    def test_a_system_without_groups_to_kill_starts_each_process_in_a_group_a_ctrl_c_misses_and_ends_its_job
      process = FakeProcess.new
      SharedKernel::Generic::Processes::ProcessGroup.kill(FakeWindows::JOB, process, FakeJobs.new(process))

      assert_equal([{ new_pgroup: true }] * 2, [JOB_HELD.new.spawn_options(true), JOB_HELD.new.spawn_options(7)])
      assert_equal([[:terminate, FakeWindows::JOB]], process.calls)
    end

    def test_a_system_without_groups_keeps_a_job_that_ends_what_it_holds_once_it_closes
      process = FakeProcess.new
      job = FakeJobs.new(process).keep({}, process)

      assert_equal([FakeWindows::JOB, [[:create_job], [:kill_on_close, FakeWindows::JOB]]], [job, process.calls])
    end

    def test_a_job_takes_a_process_by_a_handle_that_it_closes_again_and_closes_itself_once_released
      process = FakeProcess.new
      jobs = FakeJobs.new(process)
      jobs.adopt(FakeWindows::JOB, FakeProcess::PID)
      jobs.release(FakeWindows::JOB, process)

      assert_equal([*taking, [:close, FakeWindows::JOB]], process.calls)
    end

    def test_each_refusal_of_windows_raises_with_the_step_and_its_error_and_closes_what_it_opened
      assert_equal(REFUSALS.map { |_, outcome| outcome }, REFUSALS.map { |answers, _| refused(answers) })
    end

    # The message of the refusal when Windows answers as +answers+ say, and
    # the last call before it.
    def refused(answers)
      process = FakeProcess.new
      jobs = FakeJobs.new(process, answers)
      error = assert_raises(SharedKernel::Generic::Processes::Job::Refused) do
        jobs.adopt(jobs.keep({}, process), FakeProcess::PID)
      end
      [error.message, process.calls.last]
    end

    LEFT = "so the processes that its poka-yokes start could outlive its red rabbit test."
    REFUSALS = [
      [{ create_job: 0 }, ["Windows refused to make a job for a project process (error 5), #{LEFT}", [:create_job]]],
      [
        { kill_on_close: 0 },
        [
          "Windows refused to make the job of a project process end what it holds when it closes (error 5), #{LEFT}",
          [:close, FakeWindows::JOB],
        ],
      ],
      [
        { open_process: 0 },
        ["Windows refused to open a project process to put it in its job (error 5), #{LEFT}", [:open_process, FakeProcess::PID]],
      ],
      [
        { process_id: FakeProcess::PID - 2 },
        ["Windows opened another process for project process #{FakeProcess::PID}, #{LEFT}", [:close, FakeWindows::HANDLE]],
      ],
      [
        { assign_process: 0 },
        ["Windows refused to put a project process in its job (error 5), #{LEFT}", [:close, FakeWindows::HANDLE]],
      ],
    ].freeze
    private_constant(:LEFT, :REFUSALS)

    def test_a_process_that_ended_before_its_job_could_take_it_is_no_refusal
      process = FakeProcess.new

      assert_nil(FakeJobs.new(process, assign_process: 0, ended: true).adopt(FakeWindows::JOB, FakeProcess::PID))
    end

    # Windows refuses a process that has just exited until it lets the process
    # go, a moment after the exit and before the process's handle is signaled.
    def test_a_process_that_is_still_ending_when_refused_gets_a_second_to_end
      process = FakeProcess.new
      FakeJobs.new(process, assign_process: 0, ended: true).adopt(FakeWindows::JOB, FakeProcess::PID)

      assert_includes(process.calls, [:ended, FakeWindows::HANDLE, 1000])
    end

    def test_a_recorded_group_is_left_to_the_job
      process = FakeProcess.new

      assert_equal([nil, []], [JOB_HELD.new.kill_group(51, process), process.calls])
    end

    def test_a_job_calls_windows_through_fiddle
      assert_instance_of(SharedKernel::Generic::Processes::JobObjects, JOB_HELD.const_get(:WINDOWS).call)
    end

    def test_a_kept_group_on_the_system_without_groups_is_a_job_and_a_process_starts_in_a_group_of_its_own
      process = FakeProcess.new
      group = SharedKernel::Generic::Processes::KeptGroup.new({}, process, FakeJobs.new(process))

      assert_equal([FakeWindows::JOB, { new_pgroup: true }], [group.id, group.spawn_options])
    end

    def test_a_kept_group_takes_its_process_into_the_job_ends_what_the_job_holds_and_closes_it
      process = FakeProcess.new
      group = SharedKernel::Generic::Processes::KeptGroup.new({}, process, FakeJobs.new(process))
      group.adopt(FakeProcess::PID)
      group.kill_rest

      assert_equal(
        [nil, [*making, *taking, [:terminate, FakeWindows::JOB], [:close, FakeWindows::JOB]]],
        [group.id, process.calls]
      )
    end

    private def making
      [[:create_job], [:kill_on_close, FakeWindows::JOB]]
    end

    private def taking
      handle = FakeWindows::HANDLE
      [
        [:open_process, FakeProcess::PID],
        [:process_id, handle],
        [:assign_process, FakeWindows::JOB, handle],
        [:close, handle],
]
    end
  end
end
