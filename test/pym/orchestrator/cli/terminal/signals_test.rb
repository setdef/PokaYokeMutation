# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/cli"
require "stringio"
require_relative("../../../../support/signals_run")

module PokaYokeMutation
  # Checks what the command does with the first signal that stops a run: it
  # says so at once, before anything is cleaned up, whatever the signal, and
  # leaves the exit status as a signal leaves it.
  class TerminalSignalsTest < Minitest::Test
    parallelize_me!

    include SignalsRun

    # The signals that stop a run, as far as the system has them: Windows has
    # no `HUP`.
    HANDLED = (%w[INT TERM HUP] & Signal.list.keys).freeze
    public_constant(:HANDLED)

    def test_the_first_interrupt_is_told_before_the_cleanup_begins
      pipeline, status, err = signalled(["INT"])

      assert_equal("Stopping (INT): #{SAY} Press Ctrl-C again to leave the files.\n", pipeline.at_cleanup)
      assert_equal([130, "cleaned\nStopped by INT.\n"], [status, err.delete_prefix(pipeline.at_cleanup)])
    end

    def test_on_a_terminal_the_line_starts_on_a_line_of_its_own_after_a_progress_bar_that_has_no_line_break
      trapper = Trapper.new
      err = Terminal.new(+"bar")
      err.seek(0, IO::SEEK_END)
      pipeline = Signalled.new(trapper, ["INT"], err)
      ended(pipeline, trapper, err)

      assert_equal("bar\nStopping (INT): #{SAY} Press Ctrl-C again to leave the files.\n", pipeline.at_cleanup)
    end

    def test_a_terminate_signal_and_a_hangup_say_which_signal_to_send_again
      names = HANDLED - ["INT"]
      lines = names.map { |name| signalled([name]).first.at_cleanup }

      assert_equal(names.map { |name| "Stopping (#{name}): #{SAY} Send #{name} again to leave the files.\n" }, lines)
    end

    def test_each_signal_ends_the_run_with_128_plus_its_number
      assert_equal(HANDLED.map { |name| Signal.list[name] + 128 }, HANDLED.map { |name| signalled([name])[1] })
    end

    def test_a_second_signal_is_not_told_again
      _, status, err = signalled(%w[INT INT])

      assert_equal([130, 1], [status, err.scan("Stopping").size])
    end

    def test_the_first_signal_starts_the_time_of_the_cleanup_and_a_second_does_not
      trapper = Trapper.new
      limit = Limit.new
      err = StringIO.new
      pipeline = Signalled.new(trapper, %w[INT INT], err)
      signals = Orchestrator::CLI::Terminal::Signals.new(err, trapper:, limit:)
      signals.watching { Orchestrator::CLI.call(["verify"], stderr: err, pipeline:, root: Dir.pwd, signals:) }

      assert_equal(1, limit.starts)
    end

    def test_a_signal_that_comes_where_signals_wait_ends_the_run_once_they_are_allowed_again
      trapper = Trapper.new
      steps = []
      Orchestrator::CLI::Terminal::Signals.new(StringIO.new, trapper:, limit: Limit.new).watching do
        Thread.handle_interrupt(Object => :never) { trapper.deliver("INT").then { steps << :delivered } }
      rescue Interrupt
        steps << :raised
      end

      assert_equal(%i[delivered raised], steps)
    end

    def test_the_status_is_the_same_when_standard_error_has_no_reader
      trapper = Trapper.new
      pipeline = Signalled.new(trapper, ["TERM"], err = Closed.new)

      assert_equal([143, "cleaned\n"], ended(pipeline, trapper, err))
    end

    def test_a_signal_that_the_system_has_no_name_for_leaves_the_others_handled
      trapper = Trapper.new(unsupported: ["HUP"])
      err = StringIO.new
      ended(Signalled.new(trapper, ["INT"], err), trapper, err)

      assert_equal(%w[INT TERM], trapper.traps.keys.sort)
    end

    def test_a_signal_that_had_no_handler_has_the_default_one_again_after_the_run
      trapper = Trapper.new(previous: nil)
      err = StringIO.new
      ended(Signalled.new(trapper, [], err), trapper, err)

      assert_equal(["DEFAULT"] * 3, trapper.traps.values)
    end

    def test_the_handling_for_the_executable_is_built_without_arguments
      signals = Orchestrator::CLI::Terminal::Signals.system

      assert_instance_of(Orchestrator::CLI::Terminal::Signals, signals)
    end

    def test_the_handlers_that_stood_before_the_run_stand_again_after_it
      trapper = Trapper.new
      trapper.trap("INT") { :mine }
      before = trapper.traps["INT"]
      err = StringIO.new
      ended(Signalled.new(trapper, [], err), trapper, err)

      assert_same(before, trapper.traps["INT"])
    end

    private def signalled(names)
      trapper = Trapper.new
      pipeline = Signalled.new(trapper, names, err = StringIO.new)
      [pipeline, *ended(pipeline, trapper, err)]
    end
  end
end
