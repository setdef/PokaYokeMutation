# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/minimum_miss_rate"
require "pym/orchestrator/miss_rate"
require "pym/orchestrator/pending"
require "pym/orchestrator/verification/outcome"

module PokaYokeMutation
  # Checks what a trial's outcome tells the listener it is given: a trial that
  # ran its red rabbits through the poka-yokes tells it the run completed, with
  # their results, one that ended at the plan tells it the results so far, and
  # one that stopped at a green rabbit test that found no
  # poka-yoke tells it that the run was without one.
  class VerificationOutcomeTest < Minitest::Test
    parallelize_me!

    include SampleValues

    # A listener that notes what it hears.
    class Listener
      attr_reader :heard

      def initialize
        @heard = []
      end

      def completed(results)
        @heard << [:completed, results]
      end

      def ended_at_plan(results)
        @heard << [:ended_at_plan, results]
      end

      def without_poka_yoke
        @heard << [:without_poka_yoke]
      end
    end
    private_constant(:Listener)

    def test_a_trial_that_ran_its_red_rabbits_tells_the_listener_the_run_completed_with_their_results
      listener = Listener.new
      results = results_of("Rejected", "NoControls")
      Orchestrator::Verification::Outcome.completed(results).tell(listener)

      assert_equal([[:completed, results]], listener.heard)
    end

    def test_a_trial_that_had_no_red_rabbit_still_tells_the_listener_the_run_completed_with_no_result
      listener = Listener.new
      Orchestrator::Verification::Outcome.completed([]).tell(listener)

      assert_equal([[:completed, []]], listener.heard)
    end

    def test_a_trial_that_stopped_at_its_green_rabbit_test_tells_the_listener_that_it_found_no_poka_yoke
      listener = Listener.new
      Orchestrator::Verification::Outcome.without_poka_yoke.tell(listener)

      assert_equal([[:without_poka_yoke]], listener.heard)
    end

    def test_a_trial_that_ran_its_red_rabbits_gives_the_miss_rate_of_every_result
      results = results_of("Rejected", "Timeout", "FalselyAccepted", "NoControls", "Ignored")

      assert_equal(
        Orchestrator::MissRate.new(misses: 2, detected: 2),
        Orchestrator::Verification::Outcome.completed(results).tell(Listener.new)
      )
    end

    def test_a_trial_that_ended_at_its_plan_tells_the_listener_the_results_so_far
      listener = Listener.new
      results = [*results_of("NoControls"), pending]
      Orchestrator::Verification::Outcome.ended_at_plan(results).tell(listener)

      assert_equal([[:ended_at_plan, results]], listener.heard)
    end

    def test_a_trial_that_ended_at_its_plan_gives_the_minimum_miss_rate
      results = [*results_of("NoControls", "Ignored", "CompileError"), pending, pending]

      assert_equal(
        Orchestrator::MinimumMissRate.new(no_controls: 1, pending: 2),
        Orchestrator::Verification::Outcome.ended_at_plan(results).tell(Listener.new)
      )
    end

    def test_a_trial_that_found_no_poka_yoke_gives_no_miss_rate
      assert_nil(Orchestrator::Verification::Outcome.without_poka_yoke.tell(Listener.new))
    end

    private def pending
      Orchestrator::Pending.of(red_rabbit_test)
    end

    private def results_of(*statuses)
      statuses.map { |status| red_rabbit_result(status:) }
    end
  end
end
