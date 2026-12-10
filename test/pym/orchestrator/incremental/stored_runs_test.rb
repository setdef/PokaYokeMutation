# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/stored_runs")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/stored_runs"

module PokaYokeMutation
  # Checks which stored run a run compares with, and which it keeps beside its
  # own.
  class StoredRunsTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include StoredRuns

    FIRST = "1" * 64
    SECOND = "2" * 64
    OTHER = "3" * 64
    CART = "lib/shop/cart.rb"
    private_constant(:FIRST, :SECOND, :OTHER, :CART)

    def run_of(options, results: [red_rabbit_result], **others)
      stored(results:).with(evidence: evidence(options:, **others))
    end

    def stored_runs(*runs)
      Orchestrator::Incremental::StoredRuns.new(runs)
    end

    def test_a_run_compares_with_the_stored_run_of_its_options_wherever_the_file_holds_it
      second = run_of(SECOND)

      assert_same(second, stored_runs(run_of(FIRST), second).of_options(second.evidence))
    end

    def test_a_run_of_options_that_no_stored_run_has_compares_with_the_first_stored_run
      first = run_of(FIRST)

      assert_same(first, stored_runs(first, run_of(SECOND)).of_options(evidence(options: OTHER)))
    end

    def test_the_runs_beside_a_run_are_those_of_other_options_that_ran_its_code_and_hold_results
      kept = run_of(FIRST)
      runs = stored_runs(kept, run_of(OTHER, results: []), run_of(OTHER, loaded: SECOND), run_of(SECOND))

      assert_equal([kept], runs.beside(evidence(options: SECOND), []))
    end

    def test_the_runs_beside_a_run_lose_the_results_of_the_files_it_runs_through_the_poka_yokes_again
      cart = red_rabbit_result.with(red_rabbit: red_rabbit.with(id: 8, file: CART))
      beside = stored_runs(run_of(FIRST, results: [red_rabbit_result, cart])).beside(evidence, [CART])

      assert_equal([[red_rabbit_result]], beside.map { |run| run.results.map(&:result) })
    end

    def test_a_run_left_with_no_result_is_not_held
      runs = stored_runs(run_of(FIRST), run_of(SECOND, results: []))

      assert_equal([FIRST], runs.holding_results.map { |run| run.evidence.options })
    end
  end
end
