# frozen_string_literal: true

require_relative("../../support/sample_values")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that a red rabbit's result holds its members, compares by value,
  # refuses a status that `Orchestrator::RedRabbitResult::STATUSES` doesn't hold, and comes
  # back equal from a round trip through JSON.
  class RedRabbitResultTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def test_holds_its_members
      result = red_rabbit_result

      assert_equal(
        [red_rabbit, "Rejected", "Expected 90, got 100", ["Shop::DiscountTest#test_rate"], ["Shop::DiscountTest#test_rate"]],
        [result.red_rabbit, result.status, result.status_reason, result.rejected_by, result.controls]
      )
      assert_equal([1, 41.5, false], [result.poka_yokes_completed, result.duration_ms, result.static])
    end

    def test_the_result_of_a_red_rabbit_that_did_not_run_has_its_status_and_no_poka_yoke_or_run
      unrun = {
        status_reason: nil,
        rejected_by: [],
        controls: [],
        poka_yokes_completed: nil,
        duration_ms: nil,
        static: false,
      }

      expected = { red_rabbit:, status: "CompileError", **unrun }

      assert_equal(expected, Orchestrator::RedRabbitResult.unrun(red_rabbit, "CompileError").to_h)
    end

    def test_the_result_of_a_red_rabbit_that_did_not_run_can_say_why
      result = Orchestrator::RedRabbitResult.unrun(red_rabbit, "Ignored", "No test can run it.")

      assert_equal(["Ignored", "No test can run it."], [result.status, result.status_reason])
    end

    def test_the_result_of_a_static_red_rabbit_that_did_not_run_is_static
      result = Orchestrator::RedRabbitResult.unrun_static(red_rabbit, "Ignored", "It runs once.")

      assert_equal([true, "Ignored", "It runs once."], [result.static, result.status, result.status_reason])
    end

    def test_results_with_equal_members_are_equal
      assert_equal(red_rabbit_result, Orchestrator::RedRabbitResult.new(*red_rabbit_result.to_h.values))
    end

    def test_results_with_different_statuses_differ
      refute_equal(red_rabbit_result, red_rabbit_result(status: "FalselyAccepted"))
    end

    def test_the_statuses_are_the_report_schemas_without_pending
      assert_equal(%w[Rejected FalselyAccepted NoControls CompileError RuntimeError Timeout Ignored], Orchestrator::RedRabbitResult::STATUSES)
    end

    def test_each_status_is_accepted
      statuses = Orchestrator::RedRabbitResult::STATUSES.map { |status| red_rabbit_result(status:).status }

      assert_equal(Orchestrator::RedRabbitResult::STATUSES, statuses)
    end

    def test_a_status_the_schema_does_not_have_is_refused
      error = assert_raises(ArgumentError) { red_rabbit_result(status: "Pending") }

      statuses = Orchestrator::RedRabbitResult::STATUSES.join(", ")

      assert_equal(%(unknown red rabbit status "Pending", expected one of #{statuses}), error.message)
    end

    def test_a_status_that_is_not_a_string_is_refused
      assert_raises(ArgumentError) { red_rabbit_result(status: :Rejected) }
    end

    def test_a_status_the_schema_does_not_have_is_refused_when_read_from_json
      assert_raises(ArgumentError) { Orchestrator::RedRabbitResult.from_json(red_rabbit_result.to_json.sub("Rejected", "Dead")) }
    end

    def test_a_round_trip_through_json_gives_an_equal_result
      assert_equal(red_rabbit_result, Orchestrator::RedRabbitResult.from_json(red_rabbit_result.to_json))
    end

    def test_a_result_of_a_red_rabbit_that_did_not_run_survives_a_round_trip
      result = Orchestrator::RedRabbitResult.new(
        **red_rabbit_result.to_h,
        status: "NoControls",
        status_reason: nil,
        rejected_by: [],
        poka_yokes_completed: nil,
        duration_ms: nil
      )

      assert_equal(result, Orchestrator::RedRabbitResult.from_json(result.to_json))
    end

    def test_a_missing_red_rabbit_is_refused
      assert_raises(ArgumentError) { Orchestrator::RedRabbitResult.from_h({ status: "Rejected" }.transform_keys(&:to_s)) }
    end
  end
end
