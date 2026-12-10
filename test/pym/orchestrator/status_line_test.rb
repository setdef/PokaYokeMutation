# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/no_status_line"
require "pym/orchestrator/reporters/ink"
require "pym/orchestrator/status_line"
require "stringio"

module PokaYokeMutation
  # Checks the line that a terminal shows while a stage works. The stream is a
  # StringIO, so no test depends on a real terminal.
  class StatusLineTest < Minitest::Test
    parallelize_me!

    DRAWN = "\rReading files\e[K"
    CLEARED = "\r\e[K"
    private_constant(:DRAWN, :CLEARED)

    def setup
      @io = StringIO.new
    end

    def line(columns: 80, color: false)
      Orchestrator::StatusLine.new(@io, columns, Orchestrator::Reporters::Ink.new(enabled: color))
    end

    def test_shows_its_text_from_the_start_of_the_line_and_clears_what_is_after_it
      line.show("Reading files")

      assert_equal(DRAWN, @io.string)
    end

    def test_shows_the_next_text_over_the_last_so_that_the_line_changes_in_place
      status = line
      status.show("Reading files")
      status.show("Running the tests")

      assert_equal("#{DRAWN}\rRunning the tests\e[K", @io.string)
    end

    def test_hides_the_line_it_showed
      status = line
      status.show("Reading files")
      status.hide

      assert_equal("#{DRAWN}#{CLEARED}", @io.string)
    end

    def test_hides_a_line_once
      status = line
      status.show("Reading files")
      status.hide
      status.hide

      assert_equal("#{DRAWN}#{CLEARED}", @io.string)
    end

    def test_says_whether_a_line_is_shown
      status = line
      states = [status.shown?]
      status.show("Reading files")
      states << status.shown?
      status.hide
      states << status.shown?

      assert_equal([false, true, false], states)
    end

    def test_writes_nothing_to_hide_a_line_it_never_showed
      line.hide

      assert_empty(@io.string)
    end

    def test_hides_the_line_while_a_block_writes_and_shows_it_again_below_what_the_block_wrote
      status = line
      status.show("Reading files")
      status.beside { @io.write("a warning\n") }

      assert_equal("#{DRAWN}#{CLEARED}a warning\n#{DRAWN}", @io.string)
    end

    def test_the_block_that_it_runs_beside_a_line_it_hid_gets_no_line_back
      status = line
      status.show("Reading files")
      status.hide
      status.beside { @io.write("a warning\n") }

      assert_equal("#{DRAWN}#{CLEARED}a warning\n", @io.string)
    end

    def test_writes_nothing_around_a_block_when_it_shows_no_line
      result = line.beside { 42 }

      assert_equal([42, ""], [result, @io.string])
    end

    def test_cuts_the_text_to_the_width_of_the_terminal_so_that_the_line_never_wraps
      line(columns: 7).show("Reading files")

      assert_equal("\rReading\e[K", @io.string)
    end

    def test_paints_the_text_only_when_color_is_on
      painted = [true, false].map do |color|
        @io = StringIO.new
        line(color:).show("Reading files")
        @io.string.include?("\e[36mReading files\e[39m")
      end

      assert_equal([true, false], painted)
    end

    def test_a_line_that_shows_nothing_takes_every_call_and_runs_the_block
      status = Orchestrator::NoStatusLine.new
      status.show("Reading files")

      assert_equal([false, 42], [status.shown?, status.beside { 42 }])
    end
  end
end
