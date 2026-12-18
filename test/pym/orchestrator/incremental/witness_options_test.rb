# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/witness_evidence")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks which options make the evidence of a run differ from an earlier
  # run's: each option that the results rest on does, and none that only shapes
  # the reports and the exit status does.
  class WitnessOptionsTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include WitnessEvidence

    # A value other than the default for each option that a result rests on,
    # and for each that only shapes the reports and the exit status.
    RESTING = {
      scope: ["app/**/*.rb"],
      test_runner: "rspec",
      concurrency: 3,
      max_test_runner_reuse: 0,
      timeout_ms: 1000,
      timeout_factor: 2.0,
      green_rabbit_test_timeout_minutes: 9,
      ignore_static: true,
      permit: ["Arithmetic"],
      allow_empty: true,
      minitest_test_files: ["spec/a_test.rb"],
      rspec_test_files: ["spec/a_spec.rb"],
    }.freeze
    SHAPING = {
      reporters: ["json"],
      zone_yellow: 10,
      zone_red: 30,
      andon: 20,
      log_level: "warn",
      dashboard_project: "github.com/a/b",
      dashboard_version: "main",
      dashboard_module: "core",
      dashboard_base_url: "https://example.test",
      dashboard_report_type: "mutationScore",
      incremental: true,
      force: true,
      open_report: true,
      green_rabbit_test_only: true,
      given: ["scope"],
    }.freeze
    private_constant(:RESTING, :SHAPING)

    def changes(options)
      options.to_h { |name, value| [name, change(options: { name => value })] }
    end

    def test_an_option_that_the_results_rest_on_is_a_change
      assert_equal("the options that the results rest on", change(options: { timeout_ms: 1000 }))
    end

    def test_each_option_that_the_results_rest_on_is_a_change
      resting = Orchestrator::Configure::Config.members - Orchestrator::Incremental::Evidence::AFTER_THE_RESULTS
      named = changes(RESTING)

      assert_equal([resting.sort, ["the options that the results rest on"]], [named.keys.sort, named.values.uniq])
    end

    def test_each_option_that_only_shapes_the_reports_is_no_change
      shaping = Orchestrator::Incremental::Evidence::AFTER_THE_RESULTS

      named = changes(SHAPING)

      assert_equal([shaping.sort, [nil]], [named.keys.sort, named.values.uniq])
    end

    def test_one_value_under_another_options_name_is_a_change
      tests = evidence(options: { minitest_test_files: ["test/x_test.rb"] })

      assert_equal(
        "the options that the results rest on",
        tests.change_since(evidence(options: { rspec_test_files: ["test/x_test.rb"] }))
      )
    end
  end
end
