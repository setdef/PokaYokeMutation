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
      raised = IO.stub(:pipe, recording(ends)) do
        ProjectProcess::CommandPipe.opened { raise(ArgumentError, "no worker") }
      rescue ArgumentError => e
        e
      end

      assert_kind_of(ArgumentError, raised)

      assert_equal([true, true], ends.map(&:closed?))
    end

    # An IO.pipe that adds the ends of each pipe that this thread opens to
    # +ends+. The stub answers every thread, and the tests of other classes open
    # pipes at the same time.
    def recording(ends)
      original = IO.method(:pipe)
      thread = Thread.current
      lambda do |*words, **options|
        original.call(*words, **options).tap { |made| ends.concat(made) if Thread.current.equal?(thread) }
      end
    end
  end
end
