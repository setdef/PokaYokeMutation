# frozen_string_literal: true

require_relative("../../../../support/report_building")
require "pym/orchestrator/events/plan_ready"
require "pym/orchestrator/reporters/live_log/pending"
require "pym/shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  # Checks a red rabbit that `pym` hasn't run through the poka-yokes yet, as the log holds it.
  class LiveLogPendingTest < Minitest::Test
    parallelize_me!

    include ReportBuilding

    def pending_run(red_rabbit)
      SharedKernel::Verification::RedRabbitTest.new(
        red_rabbit:,
        static: false,
        poka_yoke_ids: [Sample::LABEL_TEST],
        controls: [Sample::LABEL_TEST],
        timeout_ms: 5000
      )
    end

    def pending
      Orchestrator::Reporters::LiveLog::Pending.of(pending_run(Run.falsely_accepted.red_rabbit))
    end

    def test_the_report_holds_it_as_pending_with_the_poka_yokes_that_reach_it
      document = Sample.create { |root| JSON.parse(JSON.generate(build(root, [pending]).to_h)) }
      red_rabbit = document.dig("files", Sample::SOURCE_FILE, "mutants", 0)

      assert_valid_report(document)
      assert_equal(["Pending", [Sample::LABEL_TEST]], red_rabbit.values_at("status", "coveredBy"))
    end

    def test_it_has_no_reason_no_rejecting_poka_yoke_and_no_run
      outcome = pending
      members = %i[status_reason rejected_by poka_yokes_completed duration_ms static].map do |name|
        outcome.public_send(name)
      end

      assert_equal([nil, [], nil, nil, false], members)
    end

    def test_a_plan_gives_each_run_as_pending_and_each_red_rabbit_that_will_not_run_with_its_status_by_id
      unrun = [Run.no_controls, Run.falsely_accepted]
      plan = Orchestrator::Events::PlanReady.new(runs: [pending_run(Run.rejected.red_rabbit)], unrun:)
      statuses = Orchestrator::Reporters::LiveLog::Pending.plan(plan).to_h { |each| [each.red_rabbit.id, each.status] }

      assert_equal({ 1 => "FalselyAccepted", 2 => "Pending", 3 => "NoControls" }, statuses)
      assert_equal([1, 2, 3], statuses.keys)
    end
  end
end
