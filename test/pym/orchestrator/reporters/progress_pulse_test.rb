# frozen_string_literal: true

require_relative("../../../support/progress_run")

module PokaYokeMutation
  # What the progress reporter writes while time passes and no red rabbit test
  # ends. The tests set the clock, so none of them waits.
  class ProgressPulseTest < Minitest::Test
    parallelize_me!

    include ProgressRun::Hearing

    def test_a_log_gets_a_line_when_ten_seconds_have_gone_and_no_red_rabbit_test_has_ended
      build(terminal: false)
      start
      @clock.advance(10)
      hear(ProgressRun.pulse_beat)

      assert_equal(
        "Verifying 0% (elapsed: <1m, remaining: n/a) 0/3 red rabbits run through your poka-yokes " \
          "(0 falsely accepted, 0 with Timeout)\n",
        @io.string
      )
    end

    def test_a_log_gets_no_line_from_a_pulse_beat_before_ten_seconds_have_gone_since_the_last_line
      build(terminal: false)
      start
      @clock.advance(9)
      hear(ProgressRun.pulse_beat)

      assert_empty(@io.string)
    end

    def test_a_log_gets_a_line_every_ten_seconds_while_beats_come_and_no_red_rabbit_test_ends
      build(terminal: false)
      start
      25.times do
        @clock.advance(1)
        hear(ProgressRun.pulse_beat)
      end

      assert_equal(2, @io.string.count("\n"))
    end

    def test_a_terminal_draws_nothing_when_time_passes_and_no_red_rabbit_test_ends
      build(terminal: true)
      start
      drawn = @io.string.dup
      @clock.advance(60)
      hear(ProgressRun.pulse_beat)

      assert_equal(drawn, @io.string)
    end

    def test_a_pulse_beat_before_any_plan_writes_no_line
      build(terminal: false)
      @clock.advance(60)
      hear(ProgressRun.green_rabbit_test, ProgressRun.pulse_beat)

      assert_empty(@io.string)
    end

    def test_a_pulse_beat_of_a_plan_with_nothing_to_run_writes_no_line
      build(terminal: false)
      hear(ProgressRun.green_rabbit_test, ProgressRun.plan([]))
      @clock.advance(60)
      hear(ProgressRun.pulse_beat)

      assert_empty(@io.string)
    end
  end
end
