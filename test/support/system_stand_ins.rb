# frozen_string_literal: true

require_relative("../test_helper")
require "pym/shared_kernel/generic/processes/host"
require "pym/shared_kernel/generic/processes/process_group"

module PokaYokeMutation
  # Stand-ins for how this system holds a process with what it starts, and
  # the calls that a FakeProcess records as each way keeps, takes, and ends a
  # process: a keeper's group where the system has groups, and on Windows a
  # job whose calls into Windows a stand-in answers.
  module ::SystemStandIns
    # Windows' job object functions, answered without Windows: each call goes
    # into a FakeProcess's calls, and a call that +answers+ names answers with
    # its value.
    class FakeWindows
      JOB = 4545
      HANDLE = 4646
      public_constant(:JOB, :HANDLE)

      def initialize(process, answers = {})
        @process = process
        @answers = answers
        @opened = nil
      end

      def create_job
        answer(:create_job, JOB)
      end

      def kill_on_close(job)
        answer(:kill_on_close, 1, job)
      end

      def open_process(pid)
        @opened = pid
        answer(:open_process, HANDLE, pid)
      end

      def process_id(handle)
        answer(:process_id, @opened, handle)
      end

      # The process still runs.
      def ended?(handle, milliseconds = 0)
        answer(:ended, false, handle, milliseconds)
      end

      def assign_process(job, handle)
        answer(:assign_process, 1, job, handle)
      end

      def terminate(job)
        answer(:terminate, 1, job)
      end

      def close(handle)
        answer(:close, 1, handle)
      end

      def last_error
        5
      end

      private def answer(name, default, *arguments)
        @process.calls << [name, *arguments]
        @answers.fetch(name, default)
      end
    end

    # A JobHeld for the stand-in +process+, with a FakeWindows for each call
    # in place of Windows' functions, which records its calls in the stand-in's.
    class FakeJobs
      JOBS = SharedKernel::Generic::Processes::ProcessGroup::JobHeld
      private_constant(:JOBS)

      def initialize(process, answers = {})
        @process = process
        @answers = answers
      end

      def spawn_options(job)
        jobs.spawn_options(job)
      end

      def keep(environment, process)
        jobs.keep(environment, process)
      end

      def adopt(job, pid)
        jobs.adopt(job, pid)
      end

      def kill(job, process)
        jobs.kill(job, process)
      end

      def kill_group(group, process)
        jobs.kill_group(group, process)
      end

      def release(job, process)
        jobs.release(job, process)
      end

      private def jobs
        windows = FakeWindows.new(@process, @answers)
        JOBS.new(-> { windows })
      end
    end

    # Whether this system holds each process in a job, as Windows does.
    def jobs?
      SharedKernel::Generic::Processes::ProcessGroup.then { |groups| groups::SYSTEM.is_a?(groups::JobHeld) }
    end

    # What holds a process for a test with a FakeProcess: this system's way,
    # and on Windows JobHeld with FakeWindows, so that no made-up process ID
    # reaches Windows, where it could open a real process.
    def stand_in_system(process)
      jobs? ? FakeJobs.new(process) : SharedKernel::Generic::Processes::ProcessGroup::SYSTEM
    end

    # +process+, with stand_in_system.
    def stand_in_host(process)
      SharedKernel::Generic::Processes::Host.new(process:, system: stand_in_system(process))
    end

    # The calls that keep a group before its process starts.
    def keeping
      jobs? ? [[:create_job], [:kill_on_close, FakeWindows::JOB]] : [%i[spawn keeper]]
    end

    # The calls that put FakeProcess::PID in its group once it has started.
    def adopting
      return [] unless jobs?

      handle = FakeWindows::HANDLE
      pid = IsolationStandIns::FakeProcess::PID
      [[:open_process, pid], [:process_id, handle], [:assign_process, FakeWindows::JOB, handle], [:close, handle]]
    end

    # The calls that keep a group and put FakeProcess::PID in it.
    def holding
      [*keeping, *adopting]
    end

    # The calls with which this system ends FakeProcess::PID and its group,
    # which FakeProcess::KEEPER leads where the system has groups: one kill,
    # or, where the system kills a group until nothing in it runs, a second
    # that finds nothing left; on Windows, the job's end.
    def killing
      return [[:terminate, FakeWindows::JOB]] if jobs?

      system = SharedKernel::Generic::Processes::ProcessGroup::SYSTEM
      kills = (system == SharedKernel::Generic::Processes::ProcessGroup::Swept) ? 2 : 1
      [[:kill, :KILL, system.target(IsolationStandIns::FakeProcess::KEEPER)]] * kills
    end

    def keeper_reaped
      jobs? ? [[:close, FakeWindows::JOB]] : [[:wait2, IsolationStandIns::FakeProcess::KEEPER]]
    end

    def rest_killed
      [*killing, *keeper_reaped]
    end
  end
end
