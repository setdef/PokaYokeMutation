# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/job"
require "pym/shared_kernel/generic/processes/job/system"
require "pym/shared_kernel/generic/processes/job_objects"

module PokaYokeMutation
  # The job that holds the orchestrator and every process it starts on
  # Windows. A stand-in for Windows' job object functions answers each call,
  # so the tests run on every system.
  class JobTest < Minitest::Test
    parallelize_me!

    # Answers each call with what the test gives it, and records the calls.
    class Windows
      attr_reader :calls

      def initialize(job: 7, limited: 1, assigned: 1)
        @answers = { create_job: job, kill_on_close: limited, assign_this_process: assigned }
        @calls = []
      end

      def create_job
        answer(:create_job)
      end

      def kill_on_close(job)
        answer(:kill_on_close, job)
      end

      def assign_this_process(job)
        answer(:assign_this_process, job)
      end

      def last_error
        5
      end

      private def answer(name, *arguments)
        @calls << [name, *arguments]
        @answers[name]
      end
    end
    private_constant(:Windows)

    def test_a_join_makes_a_job_that_ends_its_processes_when_it_closes_and_puts_this_process_in_it
      windows = Windows.new

      assert_nil(SharedKernel::Generic::Processes::Job::KillOnClose.new(windows).join)
      assert_equal([[:create_job], [:kill_on_close, 7], [:assign_this_process, 7]], windows.calls)
    end

    def test_a_second_join_keeps_the_job_of_the_first
      windows = Windows.new
      job = SharedKernel::Generic::Processes::Job::KillOnClose.new(windows)
      2.times { job.join }

      assert_equal(3, windows.calls.size)
    end

    def test_each_refusal_stops_the_join_with_the_step_that_windows_refused_and_its_error
      messages = [{ job: 0 }, { limited: 0 }, { assigned: 0 }].map do |answers|
        assert_raises(SharedKernel::Generic::Processes::Job::Refused) { SharedKernel::Generic::Processes::Job::KillOnClose.new(Windows.new(**answers)).join }
          .message
      end
      steps = ["make a job", "make the job end its processes when it closes", "put this process in the job"]
      refusals = steps.map do |step|
        "Windows refused to #{step} (error 5), so the processes of the verification could outlive pym."
      end

      assert_equal(refusals, messages)
    end

    def test_a_system_with_process_groups_has_no_job_to_join
      assert_nil(SharedKernel::Generic::Processes::Job::Unneeded.for_this_process.join)
    end

    def test_a_system_without_them_gets_a_job_that_calls_windows
      job = SharedKernel::Generic::Processes::Job::KillOnClose.for_this_process

      assert_equal(
        [SharedKernel::Generic::Processes::Job::KillOnClose, SharedKernel::Generic::Processes::JobObjects],
        [job.class, job.instance_variable_get(:@windows).class]
      )
    end

    def test_the_job_of_this_system_is_the_one_for_whether_it_has_process_groups
      assert_equal(Process.respond_to?(:setpgid), SharedKernel::Generic::Processes::Job::SYSTEM == SharedKernel::Generic::Processes::Job::Unneeded)
    end
  end
end
