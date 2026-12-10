# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/process_control/child_pipes"

module PokaYokeMutation
  # This class runs serially because its tests replace `Process.clock_gettime`, which every thread shares.
  class ChildPipesTest < Minitest::Test
    Pipes = Orchestrator::ProcessControl::ChildPipes
    private_constant(:Pipes)

    def pipes
      written_from, @written = IO.pipe
      @toward, @from_child = IO.pipe
      @written_from = written_from
      Pipes.new(@written, @toward)
    end

    def pipes_that_give(*replies)
      output = Object.new
      output.define_singleton_method(:wait_readable) { |_seconds| true }
      output.define_singleton_method(:read_nonblock) { |_bytes, **| replies.shift }
      Pipes.new(@written, output)
    end

    def teardown
      [@written_from, @written, @toward, @from_child].compact.each { |pipe| pipe.close unless pipe.closed? }
    end

    def test_it_writes_a_line_and_tells_that_the_child_took_it
      taken = pipes.write("one")

      assert_equal([true, "one\n"], [taken, @written_from.gets])
    end

    def test_it_tells_that_a_pipe_that_is_closed_took_nothing
      pipes
      @written.close

      refute(Pipes.new(@written, @toward).write("one"))
    end

    def test_it_reads_a_line_and_then_nothing_when_the_child_has_ended
      reader = pipes
      @from_child.puts("two")
      @from_child.close

      assert_equal(["two\n", nil], [reader.read(5.0), reader.read(5.0)])
    end

    def test_it_raises_when_no_line_comes_in_time
      assert_raises(Pipes::DeadlinePassed) { pipes.read(0.05) }
    end

    def test_it_raises_when_the_child_has_written_half_a_line_and_nothing_more
      reader = pipes
      @from_child.write("{\"val")

      assert_raises(Pipes::DeadlinePassed) { reader.read(0.05) }
    end

    def test_it_puts_back_together_a_line_that_comes_in_two_writes
      reader = pipes_that_give("{\"val", "id\":true}\n")

      assert_equal("{\"valid\":true}\n", reader.read(5.0))
    end

    def test_each_piece_of_a_line_that_comes_gives_the_rest_of_it_the_whole_time_again
      # Each reading of the clock is 4 seconds after the one before, so a
      # limit of 5 seconds that started with the read is over before the
      # second piece.
      output = Object.new
      output.define_singleton_method(:wait_readable, &:positive?)
      replies = %W[1 0 1\n]
      output.define_singleton_method(:read_nonblock) { |_bytes, **| replies.shift }
      clock = (4.0..).step(4.0).each

      line = Process.stub(:clock_gettime, -> (*) { clock.next }) { Pipes.new(@written, output).read(5.0) }

      assert_equal("101\n", line)
    end

    def test_it_reads_a_line_that_ends_in_a_carriage_return_as_one_that_does_not
      reader = pipes
      @from_child.write("two\r\n")

      assert_equal("two\n", reader.read(5.0))
    end

    def test_it_keeps_the_lines_that_come_together_for_the_next_reads
      reader = pipes
      @from_child.write("one\r\ntwo\n")

      assert_equal(%W[one\n two\n], [reader.read(5.0), reader.read(5.0)])
    end

    def test_it_reads_the_last_line_of_a_worker_that_ended_without_a_line_feed
      reader = pipes
      @from_child.write("last")
      @from_child.close

      assert_equal(["last", nil], [reader.read(5.0), reader.read(5.0)])
    end

    def test_it_reads_a_line_in_the_default_external_encoding
      reader = pipes
      @from_child.write("caf\u00e9\n")

      assert_equal(Encoding.default_external, reader.read(5.0).encoding)
    end

    def test_it_waits_on_when_the_pipe_is_readable_and_holds_nothing
      assert_equal("three\n", pipes_that_give(:wait_readable, "three\n").read(5.0))
    end

    def test_it_closes_both_pipes
      pipes.close

      assert_equal([true, true], [@written.closed?, @toward.closed?])
    end

    def test_closing_may_find_a_line_that_the_child_never_read
      # On Windows, closing the pipe to a worker that has ended raises Errno::EPIPE.
      unreadable = Object.new
      unreadable.define_singleton_method(:close) { raise(Errno::EPIPE) }
      pipes
      Pipes.new(unreadable, @toward).close

      assert_predicate(@toward, :closed?)
    end
  end
end
