# frozen_string_literal: true

require_relative("../../../support/manual_clock")
require_relative("../../../test_helper")
require "pym/orchestrator/cleanup/limit"

module PokaYokeMutation
  # Checks the time that the cleanup of a run may take once a signal has
  # stopped it.
  class CleanupLimitTest < Minitest::Test
    parallelize_me!

    def setup
      super
      @clock = ManualClock.new
      @limit = Orchestrator::Cleanup::Limit::Countdown.new(10, clock: @clock)
    end

    def test_before_a_signal_stops_the_run_the_block_runs_whatever_the_time
      @clock.advance(1_000)

      assert_equal(:done, @limit.within { :done })
    end

    def test_the_block_runs_while_the_time_since_the_first_signal_is_below_the_limit
      @limit.start
      @clock.advance(9.5)

      assert_equal(:done, @limit.within { :done })
    end

    def test_the_block_does_not_run_once_the_limit_has_passed
      @limit.start
      @clock.advance(10)
      ran = false

      assert_nil(@limit.within { ran = true })
      refute(ran)
    end

    def test_a_second_start_does_not_move_the_limit
      @limit.start
      @clock.advance(6)
      @limit.start
      @clock.advance(5)

      assert_nil(@limit.within { :done })
    end

    def test_a_block_that_runs_past_the_limit_is_ended_at_the_limit
      limit = Orchestrator::Cleanup::Limit::Countdown.new(0.05)
      limit.start
      ended = false
      result = limit.within do
        sleep(30)
      ensure
        ended = true
      end

      assert_equal([nil, true], [result, ended])
    end

    def test_an_error_that_the_block_raises_reaches_the_caller_before_and_after_the_limit_starts
      assert_raises(Errno::EACCES) { @limit.within { raise(Errno::EACCES) } }
      @limit.start

      assert_raises(Errno::EACCES) { @limit.within { raise(Errno::EACCES) } }
    end

    def test_the_limit_of_the_executable_is_a_limit_of_thirty_seconds_that_no_signal_has_started
      assert_equal(:done, Orchestrator::Cleanup::Limit::SYSTEM.within { :done })
      assert_equal(30, Orchestrator::Cleanup::Limit::SECONDS)
    end
  end
end
