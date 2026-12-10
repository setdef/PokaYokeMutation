# frozen_string_literal: true

require "stringio"
require_relative("../../../../test_helper")
require "pym/orchestrator/cli/terminal/output"
require "pym/orchestrator/reporters/ink"
require "pym/orchestrator/status_line"

module PokaYokeMutation
  # Checks that an output passes what the command writes to its stream, and
  # turns only the failure of a reader that has gone into OutputClosed.
  class TerminalOutputTest < Minitest::Test
    CLI = Orchestrator::CLI
    Failures = Orchestrator::Failures
    Reporters = Orchestrator::Reporters
    StatusLine = Orchestrator::StatusLine
    private_constant(:CLI, :Failures, :Reporters, :StatusLine)

    parallelize_me!

    # Stands in for a stream that fails every write with `error`.
    class Failing < StringIO
      def initialize(error)
        super()
        @error = error
      end

      def write(*)
        raise(@error)
      end
    end

    # Stands in for a terminal that says how big it is.
    class Terminal < StringIO
      def tty?
        true
      end

      def winsize
        [24, 100]
      end
    end

    def test_what_is_written_reaches_the_stream
      stream = StringIO.new
      output = CLI::Terminal::Output.new(stream)
      output.puts("one", "two")
      output.write("three")
      output.flush

      assert_equal("one\ntwo\nthree", stream.string)
    end

    def test_it_says_what_the_stream_says_of_being_a_terminal
      assert_equal([false, true], [StringIO.new, Terminal.new].map { |stream| CLI::Terminal::Output.new(stream).tty? })
    end

    def test_it_says_what_the_stream_says_of_its_size
      assert_equal([24, 100], CLI::Terminal::Output.new(Terminal.new).winsize)
    end

    def test_a_stream_has_one_output_whoever_asks_for_it
      stream = StringIO.new
      output = CLI::Terminal::Output.of(stream)

      assert_same(output, CLI::Terminal::Output.of(output))
      refute_same(output, CLI::Terminal::Output.of(stream))
    end

    def test_it_has_no_status_to_take_away_until_a_status_line_is_set
      stream = Terminal.new
      output = CLI::Terminal::Output.new(stream)

      output.hide_status

      assert_equal([false, ""], [output.status_shown?, stream.string])
    end

    def test_it_takes_away_the_status_line_that_was_set_and_says_so
      stream = Terminal.new
      output = CLI::Terminal::Output.new(stream)
      line = StatusLine.new(output, 80, Reporters::Ink.new(enabled: false))
      output.shows(line)
      line.show("Reading files")
      shown = output.status_shown?
      output.hide_status

      assert_equal([true, "\rReading files\e[K\r\e[K"], [shown, stream.string])
    end

    def test_a_write_to_a_stream_whose_reader_has_gone_raises_output_closed
      output = CLI::Terminal::Output.new(Failing.new(Errno::EPIPE))

      assert_raises(Failures::OutputClosed) { output.write("text") }
      assert_raises(Failures::OutputClosed) { output.puts("text") }
    end

    def test_a_write_to_a_connection_that_the_other_end_closed_or_that_broke_raises_output_closed
      [Errno::ECONNRESET, Errno::ECONNABORTED].each do |error|
        output = CLI::Terminal::Output.new(Failing.new(error))

        assert_raises(Failures::OutputClosed, error.name) { output.write("text") }
      end
    end

    def test_any_other_failure_of_a_write_stays_itself
      output = CLI::Terminal::Output.new(Failing.new(Errno::EIO))

      assert_raises(Errno::EIO) { output.write("text") }
    end
  end
end
