# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/stored_runs")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks which of a stored run's results a run can reuse, and what a reused
  # result says.
  class StoredRunTest < Minitest::Test
    Incremental = Orchestrator::Incremental
    private_constant(:Incremental)

    parallelize_me!

    include SampleValues
    include StoredRuns

    # What a run with `now` as its evidence reuses of `run`'s results for
    # `runs`.
    def reused(run, runs, now = evidence)
      yielded = []
      run.recall(runs, now, nil).run_all(runs, nil) { |result| yielded << result }
      yielded
    end

    def test_a_run_with_the_same_evidence_reuses_each_result_with_a_reason_that_says_so
      reason = "Reused from the verification of 2026-12-01 09:14:03 UTC.\nExpected 90, got 100"

      assert_equal([red_rabbit_result.with(status_reason: reason)], reused(stored, [red_rabbit_test]))
    end

    def test_a_reused_result_with_no_reason_has_only_the_reuse_for_one
      falsely_accepted = red_rabbit_result(status: "FalselyAccepted").with(rejected_by: [], status_reason: nil)
      reused = reused(stored(results: [falsely_accepted]), [red_rabbit_test])

      assert_equal(["Reused from the verification of 2026-12-01 09:14:03 UTC."], reused.map(&:status_reason))
    end

    def test_a_reused_result_says_the_time_of_the_run_that_stored_it_and_not_the_files
      earlier = Incremental::StoredResult.new(stored_at: "2026-11-30T18:02:44Z", result: red_rabbit_result)
      reused = reused(stored.with(results: [earlier]), [red_rabbit_test])

      first_lines = reused.map { |result| result.status_reason.lines.first.chomp }

      assert_equal(["Reused from the verification of 2026-11-30 18:02:44 UTC."], first_lines)
    end

    def test_other_evidence_says_what_changed_and_since_when
      message = refusal { reused(stored, [red_rabbit_test], evidence(scope: "b" * 64)) }

      assert_equal("the files in scope changed since the verification of 2026-12-01 09:14:03 UTC", message)
    end

    def mismatch(runs, results)
      refusal { reused(stored(results:), runs) }
    end

    def other_run
      red_rabbit_test.with(red_rabbit: red_rabbit.with(id: 8))
    end

    def test_a_stored_runtime_error_is_refused_as_a_result_that_no_run_stores
      runtime_error = red_rabbit_result(status: "RuntimeError").with(rejected_by: [])

      refusal = mismatch([red_rabbit_test], [runtime_error])

      assert_equal(
        "the stored results don't match the red rabbits that pym plans to run through your poka-yokes",
        refusal
      )
    end

    def test_results_that_do_not_match_the_runs_are_refused
      other = other_run
      refusals = [
        mismatch([other], [red_rabbit_result]),
        mismatch([red_rabbit_test], [red_rabbit_result] * 2),
        mismatch([red_rabbit_test], [red_rabbit_result(status: "NoControls")]),
      ]

      assert_equal(
        ["the stored results don't match the red rabbits that pym plans to run through your poka-yokes"],
        refusals.uniq
      )
    end
  end
end
