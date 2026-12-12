# frozen_string_literal: true

require_relative("support/manual_clock")
require_relative("support/work_progress")
require_relative("test_helper")

# Whether work that a test watches ends once it has finished no step for the
# seconds it was given, however long it has gone, and never before.
class WorkProgressTest < Minitest::Test
  parallelize_me!

  def watching(clock = ManualClock.new, stalled: 1, &)
    WorkProgress.watching("The work", stalled:, clock:, &)
  end

  def test_the_value_of_work_that_finishes_is_given
    assert_equal(:done, watching { :done })
  end

  def test_work_that_finishes_no_step_for_the_seconds_fails_and_says_what_stalled
    clock = ManualClock.new
    error = assert_raises(WorkProgress::Stalled) do
      watching(clock) do
        clock.advance(1.5)
        sleep
      end
    end

    assert_equal("The work finished no step for 1 seconds.", error.message)
  end

  def test_work_that_finishes_a_step_in_time_goes_on_past_the_seconds_in_all
    clock = ManualClock.new
    finished = watching(clock) do |progress|
      5.times do
        clock.advance(0.9)
        sleep(0.1)
        progress.step
      end
      clock.call
    end

    assert_in_delta(4.5, finished)
  end

  def test_the_seconds_count_from_the_last_step
    clock = ManualClock.new
    assert_raises(WorkProgress::Stalled) do
      watching(clock) do |progress|
        clock.advance(0.9)
        progress.step
        clock.advance(1.1)
        sleep
      end
    end
  end

  def test_work_that_ends_stops_the_watch
    clock = ManualClock.new
    watching(clock) { :done }
    clock.advance(5)
    sleep(0.2)

    assert_equal(:done, watching(clock) { :done })
  end

  def test_an_error_of_the_work_is_raised
    error = assert_raises(ArgumentError) { watching { raise(ArgumentError, "wrong") } }

    assert_equal("wrong", error.message)
  end
end
