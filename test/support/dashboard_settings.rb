# frozen_string_literal: true

require_relative("../test_helper")

# The options of the dashboard reporter with StrykerJS's defaults, as
# PokaYokeMutation::Orchestrator::Reporters::Dashboard::_Settings reads them, for the tests of the parts that
# read only these.
class DashboardSettings < Data.define(
  :dashboard_project,
  :dashboard_version,
  :dashboard_module,
  :dashboard_base_url,
  :dashboard_report_type
)
  BASE_URL = "https://dashboard.stryker-mutator.io"
  public_constant(:BASE_URL)

  def initialize(
    dashboard_project: nil,
    dashboard_version: nil,
    dashboard_module: nil,
    dashboard_base_url: BASE_URL,
    dashboard_report_type: "full"
  )
    super
  end

  # @dynamic dashboard_project, dashboard_version, dashboard_module, dashboard_base_url, dashboard_report_type
end
