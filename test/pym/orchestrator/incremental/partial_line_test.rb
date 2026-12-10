# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/incremental/partial"
require "pym/orchestrator/incremental/store"

module PokaYokeMutation
  # Checks the line of a run that reuses some stored results and runs the
  # other red rabbits through the poka-yokes, with a stand-in for the split.
  class PartialLineTest < Minitest::Test
    parallelize_me!

    include SampleValues

    Split = Data.define(:kept, :rest)
    WHEN = "2026-12-01 09:14:03 UTC"
    WHY = "only files of poka-yokes changed since the verification of %<when>s"
    private_constant(:Split, :WHEN, :WHY)

    def line(kept)
      Orchestrator::Incremental::Partial.line(Split.new(kept:, rest: [red_rabbit_test] * 3), WHEN, WHY)
    end

    def test_a_line_that_reuses_results_says_how_many_and_from_when
      kept = [Orchestrator::Incremental::StoredResult.new(stored_at: "2026-12-01T09:14:03Z", result: red_rabbit_result)]

      assert_equal(
        "Reusing the stored results of 1 red rabbit from the verification of #{WHEN}, running 3 red rabbits " \
          "through your poka-yokes, and storing the results in reports/pym-incremental.json: only files of " \
          "poka-yokes changed since the verification of #{WHEN}.",
        line(kept)
      )
    end

    def test_a_line_without_results_to_reuse_says_only_what_pym_runs_through_your_poka_yokes
      assert_equal(
        "Running 3 red rabbits through your poka-yokes, and storing the results in reports/pym-incremental.json: " \
          "only files of poka-yokes changed since the verification of #{WHEN}.",
        line([])
      )
    end
  end
end
