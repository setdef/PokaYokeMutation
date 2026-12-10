# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/release_wait"
require "stringio"

module PokaYokeMutation
  # Checks what a process started ahead says when its standard input ends
  # before pym releases it.
  class ReleaseWaitTest < Minitest::Test
    parallelize_me!

    def test_a_pipe_that_ends_without_the_line_says_which_test_the_process_waited_for
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { ProjectProcess::ReleaseWait.new(StringIO.new).await }

      assert_equal(
        "pym ended this process's standard input before it released the process to run its red rabbit test.",
        error.message
      )
    end
  end
end
