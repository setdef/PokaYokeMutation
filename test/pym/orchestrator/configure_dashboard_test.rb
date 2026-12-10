# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that Configure reads the options of the dashboard reporter from the
  # configuration file and the command line, and refuses a value of the wrong
  # type for each, as StrykerJS's schema does.
  class ConfigureDashboardTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    FILE = <<~KDL
      dashboard {
        project "github.com/acme/shop"
        version main
        module core
        base-url "https://dashboard.test/api"
        report-type mutationScore
      }
    KDL
    FIELDS = %i[dashboard_project dashboard_version dashboard_module dashboard_base_url dashboard_report_type].freeze
    ADDRESS = "an http or https address with no query or fragment"
    WRONG_VALUES = [
      ["project", 5, "a string"],
      ["version", nil, "a string"],
      ["module", 7, "a string"],
      *[
        nil,
        3,
        "dashboard.stryker-mutator.io",
        "ftp://dashboard.test",
        "https://",
        "https://dashboard.test/api?a=1",
        "https://dashboard.test/api#top",
        "https://dashboard.test/a b",
  ].map { |value| ["baseUrl", value, ADDRESS] },
    ].freeze
    RIGHT_VALUES = {
      project: ["", "github.com/acme/shop"],
      baseUrl: ["https://dashboard.stryker-mutator.io", "http://127.0.0.1:8080", "https://a.test/b/"],
      reportType: %w[full mutationScore],
    }.freeze
    private_constant(:FILE, :FIELDS, :ADDRESS, :WRONG_VALUES, :RIGHT_VALUES)

    def test_reads_the_options_from_the_file
      config = configure(kdl_config(FILE))

      assert_equal(
        ["github.com/acme/shop", "main", "core", "https://dashboard.test/api", "mutationScore"],
        FIELDS.map { |field| config.public_send(field) }
      )
    end

    def test_reads_the_options_with_their_dots_from_the_command_line_over_the_file
      config = configure(
        kdl_config(FILE),
        options: { "dashboard.project": "github.com/acme/other", "dashboard.reportType": "full" }
      )

      assert_equal(["github.com/acme/other", "full"], [config.dashboard_project, config.dashboard_report_type])
    end

    WRONG_VALUES.each_with_index do |(name, value, takes), index|
      define_method(:"test_a_value_of_the_wrong_type_for_dashboard_#{name}_names_the_option_#{index}") do
        message = refusal(kdl_options({ dashboard: { name => value } }))

        assert_equal(
          %("dashboard.#{kdl_name(name)}" in .config/pym/config.kdl takes #{takes}, ) +
            "but its value is #{kdl_values(value)}.",
          message
        )
      end
    end

    RIGHT_VALUES.each do |name, values|
      define_method(:"test_the_edge_values_of_dashboard_#{name}_are_accepted") do
        values.each do |value|
          config = configure(kdl_options({ dashboard: { name => value } }))

          assert_instance_of(Orchestrator::Configure::Config, config)
        end
      end
    end
  end
end
