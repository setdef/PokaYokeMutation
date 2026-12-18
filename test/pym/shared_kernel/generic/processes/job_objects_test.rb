# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/job_objects"

module PokaYokeMutation
  # The calls into Windows' job object functions that the orchestrator's job
  # makes. A
  # stand-in for Fiddle's functions records each call and answers it, so the
  # tests run on every system.
  class JobObjectsTest < Minitest::Test
    parallelize_me!

    # A pseudo handle, which GetCurrentProcess gives for the process that
    # calls it.
    CURRENT = -1
    private_constant(:CURRENT)

    def setup
      @calls = []
      @windows = SharedKernel::Generic::Processes::JobObjects.new(-> (name) { function(name) }, -> { 87 })
    end

    def test_a_job_has_no_name_and_the_default_security
      assert_equal([7, [[:CreateJobObjectW, 0, 0]]], [@windows.create_job, @calls])
    end

    def test_the_job_ends_its_processes_when_it_closes_and_has_no_other_limit
      answer = @windows.kill_on_close(7)
      name, job, kind, limits, size = @calls.first
      # LimitFlags, a DWORD after two LARGE_INTEGERs, holds
      # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE, and every other byte is zero.
      expected = ("\0" * 16) + [0x2000].pack("L<") + ("\0" * 124)

      assert_equal([1, :SetInformationJobObject, 7, 9, 144], [answer, name, job, kind, size])
      assert_equal(expected.b, limits.to_str(size))
    end

    def test_the_process_that_asks_goes_in_the_job
      assert_equal(
        [1, [[:GetCurrentProcess], [:AssignProcessToJobObject, 7, CURRENT]]],
        [@windows.assign_this_process(7), @calls]
      )
    end

    # PROCESS_SET_QUOTA and PROCESS_TERMINATE, which AssignProcessToJobObject
    # needs, PROCESS_QUERY_LIMITED_INFORMATION, which GetProcessId needs, and
    # SYNCHRONIZE, which a wait needs, in a handle that no child inherits.
    def test_a_process_opens_with_the_rights_that_a_job_needs_and_no_inheritance
      assert_equal([7, [[:OpenProcess, 0x0010_1101, 0, 4242]]], [@windows.open_process(4242), @calls])
    end

    def test_each_call_on_a_handle_passes_the_handle_and_answers_as_windows_does
      answers = [@windows.process_id(9), @windows.ended?(9), @windows.assign_process(7, 9), @windows.close(9)]
      expected = [
        [:GetProcessId, 9],
        [:WaitForSingleObject, 9, 0],
        [:AssignProcessToJobObject, 7, 9],
        [:CloseHandle, 9],
]

      assert_equal([[1, false, 1, 1], expected], [answers, @calls])
    end

    def test_a_wait_for_a_process_to_end_gives_windows_the_milliseconds_it_may_take
      assert_equal([false, [[:WaitForSingleObject, 9, 250]]], [@windows.ended?(9, 250), @calls])
    end

    # Exit code 0, as Ruby's KILL gives on Windows.
    def test_ending_a_job_ends_each_process_with_exit_code_zero
      assert_equal([1, [[:TerminateJobObject, 7, 0]]], [@windows.terminate(7), @calls])
    end

    def test_the_last_error_is_the_one_that_fiddle_kept_from_the_last_call
      assert_equal(87, @windows.last_error)
    end

    private def function(name)
      answers = { CreateJobObjectW: 7, GetCurrentProcess: CURRENT, OpenProcess: 7 }
      lambda do |*arguments|
        @calls << [name, *arguments]
        answers.fetch(name, 1)
      end
    end
  end
end
