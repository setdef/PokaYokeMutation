# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/scripted_isolation")
require_relative("../../../test_helper")
require "pym/orchestrator/verification/schedule"
require "pym/orchestrator/verification/slowdown"

module PokaYokeMutation
  # Checks when a red rabbit test runs again, and with what limit, with a
  # stand-in for the isolation adapter, so it runs on every system.
  class VerificationScheduleTest < Minitest::Test
    Verification = Orchestrator::Verification
    private_constant(:Verification)

    parallelize_me!

    include SampleValues

    def green_rabbit_test
      green_rabbit_test_result.with(
        results: [
        sample_result(status: "passed", failure_message: nil).with(duration_ms: 2000.0),
        ]
      )
    end

    def static_run(id)
      static = red_rabbit_test.with(red_rabbit: red_rabbit.with(id:), static: true)
      static.with(poka_yoke_ids: [sample_poka_yoke.id], timeout_ms: 8000)
    end

    def run_static(statuses, controls = {})
      isolation = ScriptedIsolation.new(statuses.merge(controls))
      results = []
      schedule = Verification::Schedule.new(isolation, Verification::Slowdown.new(green_rabbit_test, 4))
      runs = statuses.keys.map { |id| static_run(id) }
      schedule.run_all(runs) { |result| results << [result.red_rabbit.id, result.status] }
      [isolation, results]
    end

    def slowed
      { -1 => ["FalselyAccepted 3000"], -2 => ["FalselyAccepted 2500"] }
    end

    def test_the_runs_that_timed_out_run_again_beside_each_other_once_every_other_run_has_ended
      isolation, = run_static(
        { 1 => %w[Timeout FalselyAccepted], 2 => %w[Rejected], 3 => %w[Timeout Rejected] },
        slowed
      )

      assert_equal([[1, 2, 3], [-1, -2], [1, 3]], isolation.calls)
    end

    def test_a_run_again_has_its_limit_times_the_slowdown_that_its_controls_measured
      isolation, = run_static({ 1 => %w[Timeout FalselyAccepted], 2 => %w[Timeout FalselyAccepted] }, slowed)

      assert_equal([12_000, 12_000], isolation.limits.last)
    end

    def test_a_red_rabbit_whose_run_timed_out_has_the_status_of_its_run_again
      _, results = run_static(
        { 1 => %w[Timeout FalselyAccepted], 2 => %w[FalselyAccepted], 3 => %w[Timeout Timeout] },
        slowed
      )

      assert_equal([[2, "FalselyAccepted"], [1, "FalselyAccepted"], [3, "Timeout"]], results)
    end

    def test_each_run_that_timed_out_runs_again_alone_when_no_baseline_measured_a_slowdown
      isolation, results = run_static(
        { 1 => %w[Timeout FalselyAccepted], 3 => %w[Timeout Rejected] },
        { -1 => ["Rejected 10"], -2 => ["Timeout 32000"] }
      )

      assert_equal([[[1, 3], [-1, -2], [1], [3]], [[8000], [8000]]], [isolation.calls, isolation.limits.last(2)])
      assert_equal([[1, "FalselyAccepted"], [3, "Rejected"]], results)
    end

    def test_a_run_that_did_not_time_out_runs_once
      isolation, results = run_static({ 1 => %w[FalselyAccepted], 2 => %w[RuntimeError] })

      assert_equal([[[1, 2]], [[1, "FalselyAccepted"], [2, "RuntimeError"]]], [isolation.calls, results])
    end
  end
end
