# frozen_string_literal: true

require_relative("../../../../support/progress_run")

# The tests set the clock, so none of them waits.
class ProgressLinesTest < Minitest::Test
  parallelize_me!

  include ProgressRun::Hearing

  NONE_MISSED = "red rabbits run through your poka-yokes (0 falsely accepted, 0 with Timeout)"
  private_constant(:NONE_MISSED)

  def tick(seconds, id)
    @clock.advance(seconds)
    hear(ProgressRun.red_rabbit_test_completed(id, "Rejected"))
  end

  def test_writes_nothing_until_ten_seconds_of_the_run_have_gone
    build(terminal: false)
    start
    @clock.advance(9.5)
    hear(ProgressRun.red_rabbit_test_completed(1, "Rejected"))

    assert_empty(@io.string)
  end

  def test_appends_a_line_each_ten_seconds
    build(terminal: false)
    start
    [[10, 1], [5, 2], [5, 3]].each { |seconds, id| tick(seconds, id) }

    assert_equal(
      [
        "Verifying 54% (elapsed: <1m, remaining: <1m) 1/3 #{NONE_MISSED}",
        "Verifying 100% (elapsed: <1m, remaining: n/a) 3/3 #{NONE_MISSED}",
      ],
      @io.string.lines.map(&:chomp)
    )
  end

  def test_ends_no_line_when_the_run_completes
    build(terminal: false)
    start
    @clock.advance(10)
    hear(ProgressRun.red_rabbit_test_completed(1, "Rejected"))
    written = @io.string.dup
    hear(ProgressRun.completed)

    assert_equal(written, @io.string)
  end

  def test_weighs_a_static_red_rabbit_by_its_poka_yokes_and_the_overhead_of_the_green_rabbit_test
    build(terminal: false)
    start
    @clock.advance(12)
    hear(ProgressRun.red_rabbit_test_completed(2, "Timeout"))

    assert_equal(
      "Verifying 27% (elapsed: <1m, remaining: <1m) 1/3 red rabbits run through your poka-yokes " \
        "(0 falsely accepted, 1 with Timeout)\n",
      @io.string
    )
  end

  def test_weighs_each_red_rabbit_the_same_when_no_poka_yoke_took_any_time
    build(terminal: false)
    hear(ProgressRun.green_rabbit_test([["slow", 0.0], ["fast", 0.0]], total: 0.0), ProgressRun.plan)
    @clock.advance(10)
    hear(ProgressRun.red_rabbit_test_completed(3, "Rejected"))

    assert_includes(@io.string, "Verifying 33% ")
  end

  def test_weighs_a_poka_yoke_that_the_green_rabbit_test_did_not_list_as_taking_no_time
    build(terminal: false)
    hear(ProgressRun.plan([ProgressRun.run(1, "unlisted"), ProgressRun.run(2, "unlisted")]))
    @clock.advance(10)
    hear(ProgressRun.red_rabbit_test_completed(1, "Rejected"))

    assert_includes(@io.string, "Verifying 50% ")
  end
end
