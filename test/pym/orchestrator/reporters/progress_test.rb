# frozen_string_literal: true

require_relative("../../../support/progress_run")
require_relative("../../../support/testing/reporter_contract")

module PokaYokeMutation
  # The tests set the clock, so none of them waits.
  class ProgressTest < Minitest::Test
    parallelize_me!

    include Testing::ReporterContract
    include ProgressRun::Hearing

    def reporter_under_test(_config, _root)
      build(terminal: false)
      @reporter
    end

    def bar_line(percent:, times:, completed:, falsely_accepted: 0, filled: 0)
      bar = "#{'=' * filled}#{' ' * (50 - filled)}"
      "\rVerifying  [#{bar}] #{percent}% (#{times}) #{completed}/3 red rabbits run through your poka-yokes " \
        "(#{falsely_accepted} falsely accepted, 0 with Timeout)\e[K"
    end

    def test_draws_the_empty_bar_as_soon_as_the_plan_is_ready
      build(terminal: true)
      start

      assert_equal(bar_line(percent: 0, times: "elapsed: <1m, remaining: n/a", completed: 0), @io.string)
    end

    def test_draws_the_bar_again_after_each_red_rabbit_that_the_run_runs_through_the_poka_yokes
      build(terminal: true)
      start
      @io.truncate(0)
      @io.rewind
      @clock.advance(120)
      hear(ProgressRun.red_rabbit_test_completed(1, "FalselyAccepted"))

      times = "elapsed: ~2m, remaining: ~1m"
      expected = bar_line(percent: 54, completed: 1, falsely_accepted: 1, filled: 27, times:)

      assert_equal(expected, @io.string)
    end

    def test_counts_only_the_red_rabbits_that_pym_runs_through_the_poka_yokes_and_leaves_out_the_reused_ones
      build(terminal: true)
      hear(ProgressRun.green_rabbit_test, ProgressRun.plan.with(reused: [1]))
      hear(ProgressRun.red_rabbit_test_completed(1, "FalselyAccepted"))

      assert_equal(
        "0% (elapsed: <1m, remaining: n/a) 0/2 red rabbits run through your poka-yokes " \
          "(0 falsely accepted, 0 with Timeout)\e[K",
        @io.string.split("] ").last
      )
    end

    def test_draws_nothing_for_a_red_rabbit_that_the_run_does_not_run_through_the_poka_yokes
      build(terminal: true)
      start
      drawn = @io.string.dup
      hear(ProgressRun.red_rabbit_test_completed(4, "NoControls"))

      assert_equal(drawn, @io.string)
    end

    def test_ends_the_line_when_the_run_completes
      build(terminal: true)
      start
      hear(ProgressRun.completed)

      assert_equal("\e[K\n", @io.string[-4..])
    end

    def test_ends_the_line_when_the_run_is_aborted_so_that_the_error_starts_on_a_line_of_its_own
      build(terminal: true)
      start
      hear(ProgressRun.aborted)

      assert_equal("\e[K\n", @io.string[-4..])
    end

    def test_ends_the_line_once_when_the_run_is_aborted_after_it_completed
      build(terminal: true)
      start
      hear(ProgressRun.completed, ProgressRun.aborted)

      assert_equal("\e[K\n", @io.string[-4..])
    end

    def test_ends_no_line_when_the_run_is_aborted_before_it_drew_one
      build(terminal: true)
      hear(ProgressRun.green_rabbit_test, ProgressRun.aborted)

      assert_empty(@io.string)
    end

    def test_an_aborted_run_adds_no_line_to_a_log
      build(terminal: false)
      start
      hear(ProgressRun.aborted)

      assert_empty(@io.string)
    end

    def test_shows_nothing_for_a_run_that_has_no_red_rabbit_to_run_through_the_poka_yokes
      build(terminal: true)
      hear(ProgressRun.green_rabbit_test, ProgressRun.plan([]), ProgressRun.completed)

      assert_empty(@io.string)
    end

    def test_shows_nothing_for_a_result_that_comes_before_any_plan
      build(terminal: true)
      hear(ProgressRun.red_rabbit_test_completed(1, "Rejected"))

      assert_empty(@io.string)
    end

    def test_ignores_an_event_that_it_does_not_know
      build(terminal: true)
      hear(Object.new)

      assert_empty(@io.string)
    end

    def test_paints_the_bar_and_the_counts_only_when_color_is_on
      painted = [true, false].map do |color|
        build(terminal: true, color:)
        start
        hear(ProgressRun.red_rabbit_test_completed(1, "FalselyAccepted"))
        @io.string.include?("\e[31m1 falsely accepted\e[39m")
      end

      assert_equal([true, false], painted)
    end
  end
end
