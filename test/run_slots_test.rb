# frozen_string_literal: true

require_relative("support/run_limits")
require_relative("support/run_slots")
require_relative("support/sample_projects")
require_relative("support/throwaway_tests")
require_relative("test_helper")
require "concurrent/atomic/atomic_fixnum"
require "concurrent/promises"

# Whether the tests that start whole runs of `pym verify` wait for each
# other's slots, so that only a few of them run at once, and whether the wait
# for a slot costs a test none of its bound. The tests that wait are classes of
# their own, which the suite never runs.
class RunSlotsTest < Minitest::Test
  parallelize_me!

  def class_of_tests(slots, seconds, body)
    ThrowawayTests.class_of do
      # Prepended last, so that the slot is the first thing a test waits for,
      # as in a class whose bound Minitest::Test prepends.
      prepend(TimeBound.new(seconds))
      prepend(slots)

      define_method(:test_runs_the_body) { instance_exec(&body) }
    end
  end

  def errors_of(tests, count)
    runs = Array.new(count) do
      Concurrent::Promises.future_on(:io) do
        ThrowawayTests.errors_of(tests, "test_runs_the_body")
      end
    end
    runs.map(&:value!)
  end

  def running_after_two(running, release, count)
    sleep(0.01) until running.value >= 2
    sleep(0.1)
    running.value.tap { count.times { release << :go } }
  end

  def most_at_once(slots, count)
    release = Thread::Queue.new
    running = Concurrent::AtomicFixnum.new
    counting = Concurrent::Promises.future_on(:io) { running_after_two(running, release, count) }
    body = -> { running.increment.then { TimeBound.unbounded { release.pop } } }
    errors = errors_of(class_of_tests(slots, 5, body), count)
    [counting.value!, errors]
  end

  def test_no_more_tests_than_there_are_slots_run_at_once
    assert_equal([2, [[]] * 5], most_at_once(RunSlots.new(2), 5))
  end

  def test_a_test_that_waits_for_a_slot_is_not_charged_for_the_wait
    turns = Concurrent::AtomicFixnum.new

    # The test that has the slot first holds it for longer than the bound.
    body = -> { TimeBound.unbounded { sleep(1.5) } if turns.increment == 1 }

    assert_equal([[], []], errors_of(class_of_tests(RunSlots.new(1), 1, body), 2))
  end

  def test_every_test_class_that_starts_whole_runs_waits_for_a_slot
    classes = Minitest::Runnable.runnables.select { |runnable| runnable.name.to_s.start_with?("EndToEnd") }

    assert_empty(classes.reject { |runnable| runnable.ancestors.include?(RunLimits::SLOTS) })
  end
end
