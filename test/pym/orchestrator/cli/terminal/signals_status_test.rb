# frozen_string_literal: true

require_relative("../../../../support/signals_run")

module PokaYokeMutation
  # Checks what the first signal does to the status of a stage that a terminal
  # shows: the line that says the command heard the signal takes its place, so
  # nothing of the status stays once the run has stopped.
  class TerminalSignalsStatusTest < Minitest::Test
    parallelize_me!

    include SignalsRun

    # Stands in for the pipeline while a stage works on a terminal: shows the
    # status of the stage as the real log does, and takes it away as the
    # pipeline does once the run's cleanup has ended.
    class Working < Signalled
      STATUS = "Running your unchanged code through your poka-yokes (the green rabbit test)..."
      public_constant(:STATUS)

      def call(config, streams, color)
        log = Orchestrator::CLI::Terminal::Console.new(streams.stderr).log("info", color)
        log.show_status(STATUS)
        super
      ensure
        log&.hide_status
      end
    end

    def test_on_a_terminal_the_line_takes_the_place_of_the_status_that_is_shown_when_the_signal_comes
      trapper = Trapper.new
      err = Terminal.new
      pipeline = Working.new(trapper, ["INT"], err)
      ended(pipeline, trapper, err)
      drawn = "\r\e[36m#{Working::STATUS}\e[39m\e[K"
      told = "\r\e[KStopping (INT): #{SAY} Press Ctrl-C again to leave the files.\n"

      after = err.string.delete_prefix(pipeline.at_cleanup)

      assert_equal([drawn + told, "cleaned\nStopped by INT.\n"], [pipeline.at_cleanup, after])
    end
  end
end
