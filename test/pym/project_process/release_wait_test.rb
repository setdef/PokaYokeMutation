# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/release_wait"
require "stringio"

module PokaYokeMutation
  # Checks what a fresh process says when its standard input ends before pym
  # lets it start or releases its red rabbit test.
  class ReleaseWaitTest < Minitest::Test
    parallelize_me!

    def test_a_pipe_that_ends_before_the_start_says_so_and_is_closed
      input, writer = IO.pipe
      writer.close
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { ProjectProcess::ReleaseWait.started(input) }

      assert_equal(
        ["pym ended this process's standard input before it let the process start.", ""],
        [error.message, input.read]
      )
    ensure
      input&.close
    end

    def test_a_start_reads_one_line_and_leaves_the_rest_for_the_release
      wait = ProjectProcess::ReleaseWait.new(StringIO.new("\n\n"))
      wait.start

      assert_nil(wait.await)
    end

    def test_a_pipe_that_ends_without_the_line_says_which_test_the_process_waited_for
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { ProjectProcess::ReleaseWait.new(StringIO.new).await }

      assert_equal(
        "pym ended this process's standard input before it released the process to run its red rabbit test.",
        error.message
      )
    end
  end
end
