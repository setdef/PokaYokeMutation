# frozen_string_literal: true

require_relative("../../../../support/progress_run")
require "pym/orchestrator/reporters/ink"
require "pym/orchestrator/reporters/progress/line"
require "pym/orchestrator/reporters/progress/tally"

module PokaYokeMutation
  # The expected lines are the ones that StrykerJS's progress reporters write.
  class ProgressLineTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    private_constant(:Reporters)

    parallelize_me!

    PLAIN_RUN = "Verifying 50% (elapsed: ~2m, remaining: ~2m) 1/2 red rabbits run through your poka-yokes " \
      "(1 falsely accepted, 0 with Timeout)"
    private_constant(:PLAIN_RUN)

    def line(elapsed: 150.0, color: false, status: "FalselyAccepted")
      tally = Reporters::Progress::Tally.new({ 1 => 30.0, 2 => 30.0 })
      tally.record(ProgressRun.red_rabbit_test_completed(1, status).result)
      Reporters::Progress::Line.new(tally, elapsed:, ink: Reporters::Ink.new(enabled: color))
    end

    def test_the_plain_form_gives_the_percent_the_times_and_the_counts
      assert_equal(PLAIN_RUN, line.plain)
    end

    def test_the_bar_form_fills_a_bar_of_fifty_characters_to_the_work_done
      expected = "Verifying  [#{'=' * 25}#{' ' * 25}] 50% (elapsed: ~2m, remaining: ~2m) " \
        "1/2 red rabbits run through your poka-yokes (1 falsely accepted, 0 with Timeout)"

      assert_equal(expected, line.bar(200))
    end

    def test_the_bar_is_as_wide_as_the_rest_of_the_line_leaves_room_for
      text = line.bar(139)

      assert_equal([139, 10], [text.length, text[/\[(.*)\]/, 1].length])
    end

    def test_the_bar_has_no_width_when_the_rest_of_the_line_fills_the_terminal
      assert_includes(line.bar(40), "[] 50%")
    end

    def test_says_that_the_time_left_is_not_available_before_any_work_is_done
      fresh = Reporters::Progress::Line.new(
        Reporters::Progress::Tally.new({ 1 => 1.0 }),
        elapsed: 0.5,
        ink: Reporters::Ink.new(enabled: false)
      )

      assert_equal(
        "Verifying 0% (elapsed: <1m, remaining: n/a) 0/1 red rabbits run through your poka-yokes " \
          "(0 falsely accepted, 0 with Timeout)",
        fresh.plain
      )
    end

    def test_paints_the_filled_bar_green_and_a_count_above_zero_when_the_ink_is_on
      painted = line(color: true).bar(200)

      codes = ["\e[32m#{'=' * 25}\e[39m", "\e[31m1 falsely accepted\e[39m", "\e[33m"]

      assert_equal([true, true, false], codes.map { |code| painted.include?(code) })
    end

    def test_paints_a_count_of_timeouts_yellow
      assert_includes(line(color: true, status: "Timeout").plain, "\e[33m1 with Timeout\e[39m")
    end
  end
end
