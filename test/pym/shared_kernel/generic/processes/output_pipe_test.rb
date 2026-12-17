# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/output_pipe"

module PokaYokeMutation
  # How the orchestrator reads a process's standard error from its pipe and
  # keeps the end of it: what is there, without waiting, until the pipe ends.
  # A real in-process pipe stands in for the process's.
  class OutputPipeTest < Minitest::Test
    parallelize_me!

    def setup
      @reader, @writer = IO.pipe
      @pipe = SharedKernel::Generic::Processes::OutputPipe.new(@reader)
    end

    def teardown
      [@reader, @writer].each(&:close)
    end

    def copied
      @pipe.tail
    end

    def test_what_arrives_is_added_to_the_file_and_the_pipe_stays_open
      %W[one\n two].each do |chunk|
        @writer.write(chunk)
        @pipe.copy
      end

      assert_equal(["one\ntwo", true, @reader], [copied, @pipe.open?, @pipe.io])
    end

    def test_a_clear_keeps_only_what_arrives_after_it
      @writer.write("before\n")
      @pipe.copy
      @pipe.clear
      @writer.write("after\n")
      @pipe.copy

      assert_equal("after\n", copied)
    end

    def test_an_empty_pipe_copies_nothing_and_waits_for_nothing
      @pipe.copy

      assert_equal(["", true], [copied, @pipe.open?])
    end

    def test_a_pipe_that_ended_is_closed_and_waited_on_no_more
      @writer.close
      @pipe.copy

      assert_equal(["", false, nil], [copied, @pipe.open?, @pipe.io])
    end

    def test_finishing_takes_what_is_there_and_closes_the_pipe_while_its_writer_is_open
      @writer.write("last")
      @pipe.finish

      assert_equal(["last", false], [copied, @pipe.open?])
    end

    def test_taking_a_pipe_says_that_it_ended_on_the_read_that_finds_its_end
      @writer.write("all")
      @writer.close
      ended = []
      2.times { |take| @pipe.take([@reader]) { ended << take } }

      assert_equal(["all", [1]], [copied, ended])
    end

    def test_taking_a_pipe_that_is_not_ready_copies_nothing
      @writer.write("later")
      ended = []
      @pipe.take([]) { ended << :now }

      assert_equal(["", []], [copied, ended])
    end

    def test_taking_a_pipe_that_is_still_open_says_nothing
      @writer.write("some")
      ended = []
      @pipe.take([@reader]) { ended << :now }

      assert_equal(["some", []], [copied, ended])
    end

    def test_a_process_that_writes_far_more_than_the_bound_leaves_only_its_end
      # The pipe takes a slice at a time, because a pipe holds 64 KiB unless
      # the system makes it smaller, and a write into a pipe that is full waits
      # for a read.
      "#{'x' * (8192 * 4)}last\n".scan(/.{1,4096}/m).each do |slice|
        @writer.write(slice)
        @pipe.copy while @reader.wait_readable(0)
      end
      @writer.close
      @pipe.finish

      assert_equal("#{'x' * 8187}last\n", copied)
    end

    def test_the_pipe_makes_no_file
      assert_equal([@reader], @pipe.outputs)
    end
  end
end
