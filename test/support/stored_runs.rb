# frozen_string_literal: true

require_relative("../test_helper")
require "pym/orchestrator/incremental/stored_run"
require "pym/version"

module PokaYokeMutation
  # What the tests of stored results share: evidence, a stored run of this
  # version, and how to read the reason why a store can't be used. A test class
  # that includes it also includes SampleValues.
  module ::StoredRuns
    STORED_AT = "2026-12-01T09:14:03Z"
    ZERO = "0" * 64
    private_constant(:STORED_AT, :ZERO)

    # The evidence of a run whose every digest is zero but the ones that a
    # keyword gives, among them `tools`, `ruby`, and `green_rabbit_test`.
    def evidence(scope: "a" * 64, options: ZERO, loaded: ZERO, **others)
      Orchestrator::Incremental::Evidence.new(
        tools: ZERO,
        ruby: ZERO,
        options:,
        scope:,
        loaded:,
        green_rabbit_test: ZERO,
        suite: Orchestrator::Incremental::Suite.new(files: {}, poka_yokes: []),
        **others
      )
    end

    # A run stored by this version, with each of `results` stored at the time
    # that the run itself was.
    def stored(results: [red_rabbit_result])
      Orchestrator::Incremental::StoredRun.new(
        pym: PokaYokeMutation::VERSION,
        stored_at: STORED_AT,
        evidence:,
        results: results.map { |result| Orchestrator::Incremental::StoredResult.new(stored_at: STORED_AT, result:) }
      )
    end

    def refusal(&)
      assert_raises(Orchestrator::Incremental::Unusable, &).message
    end
  end
end
