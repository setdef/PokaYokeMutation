# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/process_control/line_queue"
require "pym/orchestrator/process_control/read_deadline"
require "timeout"

module PokaYokeMutation
  # Checks the lines that go to a child without the run waiting for it.
  class LineQueueTest < Minitest::Test
    parallelize_me!

    Queue = Orchestrator::ProcessControl::LineQueue
    LINE = "#{'x' * 1023}\n".freeze

    # A pipe that takes a few bytes at a time and then makes the writer wait
    # for the reader, as a pipe that is full does.
    class Slow
      attr_reader :taken

      def initialize
        @taken = +""
        @full = false
      end

      def write_nonblock(bytes, **)
        return :wait_writable if (@full = !@full)

        @taken << bytes.byteslice(0, 7)
        7
      end

      def wait_writable(_seconds)
        self
      end
    end
    private_constant(:Queue, :LINE, :Slow)

    def setup
      super
      @reader, @writer = IO.pipe
    end

    def teardown
      [@reader, @writer].each { |pipe| pipe.close unless pipe.closed? }
      super
    end

    def deadline(seconds)
      Orchestrator::ProcessControl::ReadDeadline.new(seconds)
    end

    def test_it_sends_a_line_and_a_line_feed_to_a_reader
      taken = Queue.new(@writer).add("one")

      assert_equal([true, "one\n"], [taken, @reader.gets])
    end

    def test_it_takes_lines_that_a_reader_leaves_unread_without_waiting
      queue = Queue.new(@writer)
      taken = Timeout.timeout(5) { Array.new(500) { queue.add("x" * 1023) } }

      assert(taken.all?(true))
    end

    def test_it_sends_what_it_held_back_in_order_once_the_pipe_takes_it
      pipe = Slow.new
      queue = Queue.new(pipe)
      lines = Array.new(30) { |index| "line #{index}\n" }
      lines.each { |line| queue.add(line.chomp) }

      assert_equal([true, lines.join], [queue.drain(deadline(5.0)), pipe.taken])
    end

    def test_draining_nothing_is_done_at_once
      assert(Queue.new(@writer).drain(deadline(0.0)))
    end

    def test_it_gives_up_draining_for_a_reader_that_reads_nothing
      queue = Queue.new(@writer)
      Array.new(200) { queue.add("x" * 1023) }

      refute(queue.drain(deadline(0.1)))
    end

    def test_it_gives_up_at_once_when_no_time_is_left_for_a_reader_that_reads_nothing
      queue = Queue.new(@writer)
      Array.new(200) { queue.add("x" * 1023) }

      refute(queue.drain(deadline(0.0)))
    end

    def test_it_tells_that_a_reader_that_has_gone_took_nothing
      queue = Queue.new(@writer)
      @reader.close

      refute(queue.add("one"))
      refute(queue.add("two"))
    end

    def test_it_raises_when_more_than_its_limit_waits_for_a_reader
      queue = Queue.new(@writer, 100_000)

      assert_raises(Queue::Overflow) { 200.times { queue.add(LINE.chomp) } }
    end

    def test_it_forgets_what_waits_once_it_raises_and_takes_nothing_more
      queue = Queue.new(@writer, 10)

      assert_raises(Queue::Overflow) { queue.add("x" * 11) }
      refute(queue.add("y"))
      refute(queue.drain(deadline(0.0)))
    end
  end
end
