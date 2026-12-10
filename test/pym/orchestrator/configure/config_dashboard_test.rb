# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"

module PokaYokeMutation
  # Checks the options of the dashboard reporter: the names, the defaults that
  # the Stryker website and StrykerJS give them, and that a config holds what it is given.
  class ConfigDashboardTest < Minitest::Test
    Configure = Orchestrator::Configure
    private_constant(:Configure)

    parallelize_me!

    GIVEN = {
      dashboard_project: "github.com/acme/shop",
      dashboard_version: "main",
      dashboard_module: "core",
      dashboard_base_url: "https://dashboard.test/api",
      dashboard_report_type: "mutationScore",
    }.freeze
    DEFAULTS = {
      dashboard_project: nil,
      dashboard_version: nil,
      dashboard_module: nil,
      dashboard_base_url: "https://dashboard.stryker-mutator.io",
      dashboard_report_type: "full",
    }.freeze
    private_constant(:GIVEN, :DEFAULTS)

    def config(**)
      Configure::Config.new(scope: [], test_runner: "minitest", **)
    end

    def test_the_options_that_are_not_given_have_their_defaults
      assert_equal(DEFAULTS, config.to_h.slice(*DEFAULTS.keys))
    end

    def test_holds_the_options_it_is_given
      assert_equal(GIVEN, config(**GIVEN).to_h.slice(*GIVEN.keys))
    end

    def test_the_option_names_are_strykerjss
      names = %w[dashboard.project dashboard.version dashboard.module dashboard.baseUrl dashboard.reportType]

      assert_equal(names.zip(GIVEN.keys), Configure::Config::OPTIONS.slice(*names).map { |name, field| [name, field] })
    end
  end
end
