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

    def test_the_last_error_is_the_one_that_fiddle_kept_from_the_last_call
      assert_equal(87, @windows.last_error)
    end

    private def function(name)
      answers = { CreateJobObjectW: 7, GetCurrentProcess: CURRENT }
      lambda do |*arguments|
        @calls << [name, *arguments]
        answers.fetch(name, 1)
      end
    end
  end
end
