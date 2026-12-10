# frozen_string_literal: true

require_relative("../../../../support/interrupted_pipe")
require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/line_reader"

module PokaYokeMutation
  # How a reader takes whole lines from a pipe without waiting.
  class LineReaderTest < Minitest::Test
    parallelize_me!

    def setup
      super
      @reader, @writer = IO.pipe
      @lines = SharedKernel::Generic::Processes::LineReader.new(@reader)
      @taken = []
    end

    def teardown
      [@reader, @writer].each(&:close)
      super
    end

    def read
      @lines.read { |line| @taken << line }
    end

    def test_the_start_of_a_line_waits_for_its_end
      @writer.write("par")
      first = read
      @writer.write("tial\nnext")

      assert_equal([:more, :more, ["partial\n"]], [first, read, @taken])
    end

    def test_an_empty_pipe_is_idle_and_a_closed_one_is_closed
      idle = read
      @writer.close

      assert_equal(%i[idle closed], [idle, read])
    end

    def test_finishing_takes_what_is_there_drops_a_line_left_unfinished_and_closes_the_pipe
      @writer.write("one\ntwo\nthr")
      @writer.close
      @lines.finish { |line| @taken << line }

      assert_equal([%W[one\n two\n], nil], [@taken, @lines.open_io])
    end

    def test_finishing_a_pipe_still_held_open_takes_what_is_there_without_waiting
      @writer.write("one\n")
      @lines.finish { |line| @taken << line }

      assert_equal([%W[one\n], true], [@taken, @reader.closed?])
    end

    def test_a_read_that_a_signal_interrupts_loses_no_line
      lines = SharedKernel::Generic::Processes::LineReader.new(InterruptedPipe.new(1, "one\n"))

      assert_equal([:more, %W[one\n]], [lines.read { |line| @taken << line }, @taken])
    end

    def test_finishing_a_closed_pipe_yields_nothing
      @lines.close
      @lines.finish { |line| @taken << line }

      assert_empty(@taken)
    end
  end
end
