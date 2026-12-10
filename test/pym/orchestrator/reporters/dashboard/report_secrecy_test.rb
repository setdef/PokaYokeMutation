# frozen_string_literal: true

require_relative("../../../../support/dashboard_settings")
require_relative("../../../../support/fake_dashboard")
require_relative("../../../../support/report_building")
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/dashboard/api_key"
require "pym/orchestrator/reporters/dashboard/delivery"
require "pym/orchestrator/reporters/dashboard/report"
require "pym/orchestrator/reporters/dashboard/upload"
require "stringio"

module PokaYokeMutation
  class DashboardReportSecrecyTest < Minitest::Test
    Log = Orchestrator::Log
    Reporters = Orchestrator::Reporters
    private_constant(:Log, :Reporters)

    parallelize_me!

    include ReportBuilding

    def written(**)
      stream = StringIO.new
      log = Log.new(stream, "debug")
      upload = Reporters::Dashboard::Upload.new(key: Reporters::Dashboard::ApiKey.new("a-key"), log:)
      delivery = Reporters::Dashboard::Delivery.new(DashboardSettings.new(**), {})
      Sample.create do |root|
        reporter = Reporters::Dashboard::Report.new(config: Sample.config, root:, delivery:, log:, upload:)
        Run.events.each { |event| reporter.call(event) }
      end
      stream.string
    end

    def test_a_failed_upload_leaves_the_password_out_of_the_error
      lines = written(
        dashboard_base_url: FakeDashboard.url("error").sub("http://", "http://dashboard-user:hunter2@"),
        dashboard_project: "acme/shop",
        dashboard_version: "main",
        dashboard_report_type: "mutationScore"
      )

      assert_includes(lines, "/error/api/reports/acme/shop/main. Its answer: ")
      refute_includes(lines, "dashboard-user")
      refute_includes(lines, "hunter2")
    end
  end
end
