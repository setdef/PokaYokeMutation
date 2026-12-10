# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/generic/cleanup_steps"

module PokaYokeMutation
  # What a cleanup does when a step of it raises: the steps after it still run,
  # and the first error reaches the caller, except a signal, which ends the
  # cleanup at once. The block of `every` says which exceptions are a step's
  # error; one it lets through ends the steps.
  class CleanupStepsTest < Minitest::Test
    CleanupSteps = SharedKernel::Generic::CleanupSteps
    private_constant(:CleanupSteps)

    parallelize_me!

    def test_every_step_runs_and_a_cleanup_without_errors_returns_nil
      steps = []

      assert_nil(CleanupSteps.run(-> { steps << 0 }, -> { steps << 1 }))
      assert_equal([0, 1], steps)
    end

    def test_a_step_after_one_that_raised_still_runs_and_the_first_error_reaches_the_caller
      steps = []
      error = assert_raises(ThreadError) do
        CleanupSteps.run(
          -> { raise(ThreadError, "first") }, -> { steps << :second }, -> { raise(IOError, "third") }
        )
      end

      assert_equal(["first", %i[second]], [error.message, steps])
    end

    def test_a_signal_in_a_step_ends_the_cleanup_at_once
      steps = []

      assert_raises(Interrupt) { CleanupSteps.run(-> { raise(Interrupt) }, -> { steps << :second }) }
      assert_empty(steps)
    end

    # A member whose stop notes its name in +stopped+, or raises ThreadError
    # with it when +failing+.
    Member = Struct.new(:name, :stopped, :failing) do
      def stop
        raise(ThreadError, name) if failing

        stopped << name
      end
    end
    private_constant(:Member)

    def test_stopping_all_stops_each_member_after_one_that_raised_and_empties_the_list
      stopped = []
      members = [Member.new("first", stopped, true), Member.new("second", stopped, false)]
      error = assert_raises(ThreadError) { CleanupSteps.stop_all(members) }

      assert_equal(["first", ["second"], []], [error.message, stopped, members])
    end

    def caught(step)
      step.call
      nil
    rescue => e
      e
    end

    def test_every_runs_each_step_and_steps_without_errors_return_nil
      steps = []

      assert_nil(CleanupSteps.every([-> { steps << 0 }, -> { steps << 1 }]) { |step| caught(step) })
      assert_equal([0, 1], steps)
    end

    def test_every_runs_a_step_after_one_that_failed_and_the_first_error_leaves
      steps = []
      failing = [-> { raise(ThreadError, "first") }, -> { steps << :second }, -> { raise(IOError, "third") }]
      error = assert_raises(ThreadError) { CleanupSteps.every(failing) { |step| caught(step) } }

      assert_equal(["first", %i[second]], [error.message, steps])
    end

    def test_every_ends_the_steps_at_once_for_an_exception_that_the_block_lets_through
      steps = []

      assert_raises(Interrupt) do
        CleanupSteps.every([-> { raise(Interrupt) }, -> { steps << :second }]) { |step| caught(step) }
      end
      assert_empty(steps)
    end
  end
end
