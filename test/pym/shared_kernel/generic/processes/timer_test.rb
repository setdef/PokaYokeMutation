# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/isolation/parent_process"
require "pym/shared_kernel/generic/processes/timer"

module PokaYokeMutation
  # How a run's timer counts: a fixed limit for its process to start and load,
  # and then the run's time limit, from the start of its first test.
  class TimerTest < Minitest::Test
    parallelize_me!

    def test_before_its_first_poka_yoke_a_run_has_the_limit_for_starting
      timer = SharedKernel::Generic::Processes::Timer.new(500)

      assert_in_delta(SharedKernel::Generic::Processes::Timer::START_SECONDS, timer.left, 5.0)
      refute_predicate(timer, :poka_yokes_started?)
    end

    def test_from_its_first_poka_yoke_a_run_has_its_own_limit
      timer = SharedKernel::Generic::Processes::Timer.new(60_000, 0)
      timer.poka_yokes_started

      assert_in_delta(60.0, timer.left, 5.0)
      assert_predicate(timer, :poka_yokes_started?)
    end

    def test_a_later_poka_yoke_starts_no_new_limit
      now = 100.0
      timer = SharedKernel::Generic::Processes::Timer.new(50, 0, clock: -> { now })
      timer.poka_yokes_started
      # Past the limit of the first test, so a second start that set a new
      # limit would leave time.
      now += 0.06
      timer.poka_yokes_started

      assert_in_delta(0.0, timer.left)
    end

    def test_a_timer_past_its_deadline_has_no_time_left
      assert_in_delta(0.0, SharedKernel::Generic::Processes::Timer.new(60_000, 0).left)
    end

    def test_a_timer_is_over_once_no_time_is_left
      now = 100.0
      timer = SharedKernel::Generic::Processes::Timer.new(0, 1, clock: -> { now })
      before = timer.over?
      now += 1

      assert_equal([false, true], [before, timer.over?])
    end

    def test_the_elapsed_time_counts_from_the_start_of_the_process
      now = 100.0
      timer = SharedKernel::Generic::Processes::Timer.new(60_000, clock: -> { now })
      now += 2.5

      assert_in_delta(2500.0, timer.elapsed_ms)
    end

    def test_the_limit_for_starting_is_the_fork_parents_limit_for_loading
      assert_equal(Orchestrator::Isolation::ParentProcess::LOAD_SECONDS, SharedKernel::Generic::Processes::Timer::START_SECONDS)
    end
  end
end
