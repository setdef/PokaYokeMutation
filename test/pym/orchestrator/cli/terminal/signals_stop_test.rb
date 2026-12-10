# frozen_string_literal: true

require_relative("../../../../support/signals_run")

module PokaYokeMutation
  # Checks that a command can stop itself as the first signal of a name stops
  # it, as the mutation server does when its client's input ends.
  class TerminalSignalsStopTest < Minitest::Test
    parallelize_me!

    include SignalsRun

    def test_a_stop_writes_the_line_of_a_first_signal_starts_the_cleanups_time_and_raises_its_exception
      err = StringIO.new
      limit = Limit.new
      signals = Orchestrator::CLI::Terminal::Signals.new(err, trapper: Trapper.new, limit:)
      signals.cleaning_up("ending the run")
      error = assert_raises(SignalException) { signals.stop("TERM") }

      assert_equal(
        ["SIGTERM", "Stopping (TERM): ending the run. Send TERM again to leave the files.\n", 1],
        [error.message, err.string, limit.starts]
      )
    end
  end
end
