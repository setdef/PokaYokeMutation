# frozen_string_literal: true

require_relative("../../../../support/dashboard_settings")
require_relative("../../../../support/report_building")
require "pym/orchestrator/reporters/dashboard/body"

module PokaYokeMutation
  # Checks what the request holds: the whole report, or only the score.
  class DashboardBodyTest < Minitest::Test
    parallelize_me!

    include ReportBuilding

    def body(results, **)
      Sample.create { |root| Orchestrator::Reporters::Dashboard::Body.new(DashboardSettings.new(**)).call(build(root, results)) }
    end

    def results
      [Run.falsely_accepted, Run.rejected, Run.no_controls]
    end

    def test_holds_the_whole_report_by_default
      document = JSON.parse(body(results))

      assert_valid_report(document)
      assert_equal(%w[1 2 3], document.dig("files", Sample::SOURCE_FILE, "mutants").map { |each| each["id"] })
    end

    def test_holds_the_whole_report_for_the_full_type
      assert_equal(body(results), body(results, dashboard_report_type: "full"))
    end

    def test_holds_only_the_score_for_the_mutation_score_type
      sent = JSON.parse(body(results, dashboard_report_type: "mutationScore"), symbolize_names: true)

      assert_equal({ mutationScore: 1.fdiv(3) * 100 }, sent)
    end

    def test_the_score_counts_every_red_rabbit_that_counts_toward_a_score
      results = [Run.rejected(id: 4), Run.rejected(id: 5), Run.falsely_accepted.with(status: "Ignored")]

      sent = JSON.parse(body(results, dashboard_report_type: "mutationScore"), symbolize_names: true)

      assert_equal({ mutationScore: 100.0 }, sent)
    end

    def test_the_score_is_null_when_no_red_rabbit_counts_toward_a_score
      assert_equal('{"mutationScore":null}', body([], dashboard_report_type: "mutationScore"))
    end
  end
end
