# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/scripted_isolation")
require_relative("../../../test_helper")
require "pym/orchestrator/verification/isolations"
require "pym/orchestrator/verification/slowdown"

module PokaYokeMutation
  # Checks which adapter runs each run, and that a run of either kind that
  # timed out runs again, with stand-ins for the isolation adapters, so it
  # runs on every system.
  class VerificationIsolationsTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def runs_of(statuses, static:)
      statuses.keys.map { |id| red_rabbit_test.with(red_rabbit: red_rabbit.with(id:), static:) }
    end

    # A baseline, as either adapter runs one, whose poka-yokes all accepted the code.
    BASELINE = { -1 => ["FalselyAccepted 1"] }.freeze
    private_constant(:BASELINE)

    def scripted(statuses)
      ScriptedIsolation.new(statuses.merge(BASELINE.transform_values(&:dup)))
    end

    def run_both(runtime_statuses, static_statuses)
      runtime = scripted(runtime_statuses)
      static = scripted(static_statuses)
      runs = runs_of(runtime_statuses, static: false) + runs_of(static_statuses, static: true)
      results = []
      slowdown = Orchestrator::Verification::Slowdown.new(green_rabbit_test_result, 4)
      Orchestrator::Verification::Isolations.new(runtime:, static:).run_all(runs, slowdown) do |result|
        results << [result.red_rabbit.id, result.status]
      end
      [runtime.calls, static.calls, results]
    end

    def test_a_runtime_run_that_timed_out_runs_again_before_any_static_run
      runtime_calls, static_calls, = run_both(
        { 1 => %w[Timeout FalselyAccepted], 2 => %w[Rejected] },
        { 3 => %w[Rejected] }
      )

      assert_equal([[[1, 2], [-1], [1]], [[3]]], [runtime_calls, static_calls])
    end

    def test_a_red_rabbit_whose_run_timed_out_has_the_status_of_its_run_again
      *, results = run_both({ 1 => %w[Timeout FalselyAccepted], 2 => %w[Rejected] }, { 3 => %w[Timeout Rejected] })

      assert_equal([[2, "Rejected"], [1, "FalselyAccepted"], [3, "Rejected"]], results)
    end
  end
end
