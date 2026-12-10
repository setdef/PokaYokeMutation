# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/ink"
require "pym/orchestrator/status_line"
require "stringio"

module PokaYokeMutation
  # Checks which lines a log writes at each level: a message at its level or
  # above it, and a line that isn't a log message at every level.
  class LogTest < Minitest::Test
    parallelize_me!

    WRITTEN = [
      %w[puts warn info],
      %w[puts warn info],
      %w[puts warn info],
      %w[puts warn],
      %w[puts],
      %w[puts],
      %w[puts],
    ].freeze
    private_constant(:WRITTEN)

    def written(*level)
      stream = StringIO.new
      log = Orchestrator::Log.new(stream, *level)
      %w[puts warn info].each { |kind| log.public_send(kind, kind) }
      stream.string.split("\n")
    end

    def test_each_level_writes_the_messages_at_it_and_above_it_and_every_line_that_isnt_a_message
      assert_equal(
        [%w[trace debug info warn error fatal off], WRITTEN],
        [Orchestrator::Log::LEVELS, Orchestrator::Log::LEVELS.map { |level| written(level) }]
      )
    end

    def test_a_log_built_without_a_level_writes_what_one_at_info_writes
      assert_equal(["info", written("info")], [Orchestrator::Log::DEFAULT, written])
    end

    def test_a_level_that_isnt_one_of_the_levels_is_an_error
      error = assert_raises(ArgumentError) { Orchestrator::Log.new(StringIO.new, "loud") }

      assert_equal('"loud" isn\'t a log level', error.message)
    end

    def test_each_kind_of_line_shows_each_control_character_but_the_line_breaks_as_an_escape
      stream = StringIO.new
      log = Orchestrator::Log.new(stream)
      %w[puts warn info].each { |kind| log.public_send(kind, "#{kind} \e]0;pwned\a\e[2J\nnext\tline") }

      expected = %w[puts warn info].map { |kind| "#{kind} \\e]0;pwned\\a\\e[2J\nnext\\tline\n" }

      assert_equal(expected.join, stream.string)
    end

    def on_a_terminal(level = "info")
      stream = StringIO.new
      status = Orchestrator::StatusLine.new(stream, 80, Orchestrator::Reporters::Ink.new(enabled: false))
      [Orchestrator::Log.new(stream, level, status:), stream]
    end

    def test_shows_each_status_over_the_last_and_leaves_it_shown_until_the_next_or_until_it_is_hidden
      log, stream = on_a_terminal
      log.show_status("Reading files")
      log.show_status("Running the tests")
      log.hide_status

      assert_equal("\rReading files\e[K\rRunning the tests\e[K\r\e[K", stream.string)
    end

    def test_shows_the_status_while_a_block_works_takes_it_away_and_gives_the_blocks_value
      log, stream = on_a_terminal
      value = log.working("Reading files") { stream.string.dup }

      assert_equal(["\rReading files\e[K", "\rReading files\e[K\r\e[K"], [value, stream.string])
    end

    def test_a_block_that_raises_leaves_the_status_for_hide_status_to_take_away
      log, stream = on_a_terminal
      assert_raises(ArgumentError) { log.working("Reading files") { raise(ArgumentError) } }
      log.hide_status

      assert_equal("\rReading files\e[K\r\e[K", stream.string)
    end

    def test_each_kind_of_line_comes_on_a_new_line_with_the_status_shown_again_below_it
      log, stream = on_a_terminal
      log.working("Reading files") { %w[puts warn].each { |kind| log.public_send(kind, kind) } }

      assert_equal(
        "\rReading files\e[K\r\e[Kputs\n\rReading files\e[K\r\e[Kwarn\n\rReading files\e[K\r\e[K",
        stream.string
      )
    end

    def test_a_message_that_the_level_leaves_out_does_not_disturb_the_status
      log, stream = on_a_terminal("warn")
      log.working("Reading files") { log.info("The dry run passed.") }

      assert_equal("\rReading files\e[K\r\e[K", stream.string)
    end

    def test_the_level_never_hides_the_status
      log, stream = on_a_terminal("off")
      log.working("Reading files") { stream.string.dup }

      assert_equal("\rReading files\e[K\r\e[K", stream.string)
    end

    def test_a_log_without_a_status_line_runs_the_block_that_works_and_gives_its_value
      stream = StringIO.new
      log = Orchestrator::Log.new(stream)
      value = log.working("Reading files") do
        log.puts("a warning")
        42
      end
      log.hide_status

      assert_equal([42, "a warning\n"], [value, stream.string])
    end
  end
end
