# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/scripted_isolation")
require_relative("../../../test_helper")
require "pym/orchestrator/verification/isolations"

module PokaYokeMutation
  # Checks which adapter runs each red rabbit test, and that a status of
  # `Timeout` is a red rabbit's status, with stand-ins for the isolation
  # adapters, so it runs on every system.
  class VerificationIsolationsTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def runs_of(statuses, static:)
      statuses.keys.map { |id| red_rabbit_test.with(red_rabbit: red_rabbit.with(id:), static:) }
    end

    def run_both(runtime_statuses, static_statuses)
      runtime = ScriptedIsolation.new(runtime_statuses)
      static = ScriptedIsolation.new(static_statuses)
      runs = runs_of(runtime_statuses, static: false) + runs_of(static_statuses, static: true)
      results = []
      Orchestrator::Verification::Isolations.new(runtime:, static:).run_all(runs) do |result|
        results << [result.red_rabbit.id, result.status]
      end
      [runtime.calls, static.calls, results]
    end

    def test_the_runtime_adapter_runs_the_runtime_red_rabbits_before_the_static_adapter_runs_the_static_ones
      runtime_calls, static_calls, = run_both({ 1 => %w[Rejected], 2 => %w[Rejected] }, { 3 => %w[Rejected] })

      assert_equal([[[1, 2]], [[3]]], [runtime_calls, static_calls])
    end

    def test_a_red_rabbit_whose_test_ran_past_its_time_limit_has_the_status_timeout_and_its_test_runs_once
      runtime_calls, static_calls, results = run_both({ 1 => %w[Timeout], 2 => %w[Rejected] }, { 3 => %w[Timeout] })

      statuses = [[1, "Timeout"], [2, "Rejected"], [3, "Timeout"]]

      assert_equal([[[1, 2]], [[3]], statuses], [runtime_calls, static_calls, results])
    end
  end
end
