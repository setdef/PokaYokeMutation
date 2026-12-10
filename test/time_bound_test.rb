# frozen_string_literal: true

require_relative("support/shared_run")
require_relative("support/throwaway_tests")
require_relative("test_helper")

# Whether a test that hangs fails at its bound, with an error that names the
# bound, and returns its result; whether the bound stops while a test waits
# for something that has a bound elsewhere, and while the disk keeps the
# tests waiting, and starts when the test says;
# and whether a run that tests share gives each test that asks for it the
# run's outcome or the run's error, and is made once. The tests that hang are classes of their
# own, with a bound of a second, which the suite never runs.
class TimeBoundTest < Minitest::Test
  parallelize_me!

  # The waits of a disk that keeps the tests waiting for the first +seconds+
  # after it is made, on the system's monotonic clock.
  class BusyDisk
    def initialize(seconds)
      @seconds = seconds
      @began = now
    end

    def counted
      wall = now
      wall - [wall - @began, @seconds].min
    end

    private def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end

  def errors_of(begins: nil, waits: DiskWaits.suite, &)
    ThrowawayTests.errors_of_body(1, begins:, waits:, &)
  end

  def test_a_test_that_hangs_fails_at_its_bound
    assert_equal(["The test ran past its bound of 1 seconds."], errors_of { sleep })
  end

  def test_a_test_that_waits_in_unbounded_is_not_charged_for_the_wait
    assert_empty(errors_of { TimeBound.unbounded { sleep(1.5) } })
  end

  def test_a_test_that_hangs_after_it_waited_in_unbounded_fails_at_its_bound
    errors = errors_of do
      TimeBound.unbounded { sleep(1.5) }
      sleep
    end

    assert_equal(["The test ran past its bound of 1 seconds."], errors)
  end

  def test_a_test_is_not_charged_for_the_seconds_that_the_disk_kept_it_waiting
    assert_empty(errors_of(waits: BusyDisk.new(1.5)) { sleep(2) })
  end

  def test_a_test_that_hangs_while_the_disk_keeps_it_waiting_fails_once_it_has_had_its_bound
    began = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    errors = errors_of(waits: BusyDisk.new(1.5)) { sleep }

    assert_equal(["The test ran past its bound of 1 seconds."], errors)
    assert_operator(Process.clock_gettime(Process::CLOCK_MONOTONIC) - began, :>=, 2.5)
  end

  def test_a_test_is_not_charged_before_the_time_that_it_begins
    begun = false
    errors = errors_of(begins: -> { begun }) do
      sleep(1.5)
      begun = true
      sleep
    end

    assert_equal(["The test ran past its bound of 1 seconds."], errors)
    assert(begun, "The bound passed before the test began.")
  end

  def test_a_test_that_asks_for_a_run_that_takes_longer_than_the_bound_is_not_charged_for_it
    run = SharedRun.new

    assert_empty(errors_of { assert_equal(:done, run.outcome { sleep(1.5).then { :done } }) })
  end

  def test_each_test_that_asks_for_a_run_that_fails_gets_its_error_and_the_run_is_made_once
    run = SharedRun.new
    made = 0
    failing = -> { run.outcome { made += 1 and raise(ArgumentError, "The run failed.") } }
    errors = Array.new(3) { assert_raises(ArgumentError, &failing) }

    assert_equal([["The run failed."] * 3, 1], [errors.map(&:message), made])
  end
end
