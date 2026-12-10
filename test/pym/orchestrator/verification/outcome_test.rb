# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/verification/outcome"

module PokaYokeMutation
  # Checks what a trial's outcome tells the listener it is given: a trial that
  # ran its red rabbits through the poka-yokes tells it the run completed, with
  # their results, and one that stopped at a green rabbit test that found no
  # poka-yoke tells it that the run was without one.
  class VerificationOutcomeTest < Minitest::Test
    parallelize_me!

    # A listener that notes what it hears.
    class Listener
      attr_reader :heard

      def initialize
        @heard = []
      end

      def completed(results)
        @heard << [:completed, results]
      end

      def without_poka_yoke
        @heard << [:without_poka_yoke]
      end
    end
    private_constant(:Listener)

    def test_a_trial_that_ran_its_red_rabbits_tells_the_listener_the_run_completed_with_their_results
      listener = Listener.new
      results = %i[first second]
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

    def test_each_outcome_returns_the_results_the_run_came_to
      results = %i[first second]
      outcomes = [Orchestrator::Verification::Outcome.completed(results), Orchestrator::Verification::Outcome.without_poka_yoke]

      assert_equal([results, []], outcomes.map { |outcome| outcome.tell(Listener.new) })
    end
  end
end
