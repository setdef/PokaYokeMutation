# frozen_string_literal: true

require_relative("../../test_helper")
require "minitest/mock"
require "pym/project_process/command_pipe"

module PokaYokeMutation
  # The pipe on which the fork parent gives a worker its red rabbit tests: the
  # read end goes to the block that starts the worker, and only the write end
  # stays with the parent.
  class CommandPipeTest < Minitest::Test
    parallelize_me!

    def test_the_block_gets_the_read_end_and_the_caller_keeps_the_write_end
      reader = nil
      started, writer = ProjectProcess::CommandPipe.opened { |given| (reader = given) && :started }

      assert_equal([:started, true, false], [started, reader.closed?, writer.closed?])
    ensure
      writer&.close
    end

    def test_a_start_that_raises_closes_both_ends
      ends = []
      original = IO.method(:pipe)
      raised = IO.stub(:pipe, -> { original.call.tap { |made| ends.concat(made) } }) do
        ProjectProcess::CommandPipe.opened { raise(ArgumentError, "no worker") }
      rescue ArgumentError => e
        e
      end

      assert_kind_of(ArgumentError, raised)

      assert_equal([true, true], ends.map(&:closed?))
    end
  end
end
