# frozen_string_literal: true

require_relative("../../../../support/ci_environments")
require_relative("../../../../support/dashboard_reporting")
require_relative("../../../../support/report_building")
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/dashboard/delivery"
require "pym/orchestrator/reporters/dashboard/failure"
require "pym/orchestrator/reporters/dashboard/report"
require "stringio"
require_relative("../../../../support/testing/reporter_contract")

module PokaYokeMutation
  class DashboardReportTest < Minitest::Test
    Log = Orchestrator::Log
    Reporters = Orchestrator::Reporters
    private_constant(:Log, :Reporters)

    parallelize_me!

    include Testing::ReporterContract
    include DashboardReporting

    def reporter_under_test(_config, root)
      upload = Sending.new(SHOP)
      reporter(root, env: {}, upload:, log: Log.new(StringIO.new))
    end

    def test_sends_the_report_once_when_the_run_completes_to_the_url_of_the_provider
      lines, sent = run_with

      assert_equal(
        [
          ["Log available at: https://dashboard.test/reports/shop"],
          ["https://dashboard.stryker-mutator.io/api/reports/github.com/acme/shop/feat/logging"],
        ],
        [lines, sent.map(&:first)]
      )
    end

    def test_sends_a_report_that_validates_against_the_schema
      _lines, sent = run_with

      assert_valid_report(JSON.parse(sent.first.last))
    end

    def test_sends_only_the_score_for_the_mutation_score_type
      _lines, sent = run_with(dashboard_report_type: "mutationScore")

      assert_equal({ mutationScore: 1.fdiv(3) * 100 }, JSON.parse(sent.first.last, symbolize_names: true))
    end

    def test_sends_to_the_project_and_the_version_the_options_give
      _lines, sent = run_with(
        env: {},
        dashboard_project: "github.com/acme/other",
        dashboard_version: "v2",
        dashboard_module: "core"
      )

      assert_equal(
        ["https://dashboard.stryker-mutator.io/api/reports/github.com/acme/other/v2?module=core"],
        sent.map(&:first)
      )
    end

    def test_sends_nothing_before_the_run_completes
      lines, sent = run_with(events: Run.events[..-2])

      assert_equal([[], []], [lines, sent])
    end

    def test_says_why_it_sent_nothing_when_the_project_or_the_version_has_no_value
      lines, sent = run_with(env: {})

      assert_equal([[NOT_SENT], []], [lines, sent])
    end

    def test_says_what_went_wrong_whatever_the_log_level_and_ends_normally
      lines, = run_with(answer: Reporters::Dashboard::Failure.new("The dashboard answered 500."), level: "off")

      assert_equal(["pym couldn't send the log to the dashboard. The dashboard answered 500."], lines)
    end

    def test_says_what_a_provider_lacks
      lines, = run_with(env: GITHUB.except(:GITHUB_REPOSITORY), level: "off")

      assert_equal(
        [%(pym couldn't send the log to the dashboard. The environment variable "GITHUB_REPOSITORY" is missing.)],
        lines
      )
    end

    def test_refuses_a_test_file_whose_name_is_not_utf8_when_the_report_is_full_and_names_itself
      completed = green_rabbit_test_in_file("test/caf\xE9_test.rb".b)
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { run_with(events: [completed]) }

      assert_equal(
        %(The dashboard reporter can't write the poka-yoke file "test/caf\\xE9_test.rb", because JSON holds only ) \
          "UTF-8 text and the file's name isn't. Rename the file, or take dashboard out of reporters.",
        error.message
      )
    end

    def test_takes_a_test_file_whose_name_is_not_utf8_when_the_report_is_only_the_score
      completed = green_rabbit_test_in_file("test/caf\xE9_test.rb".b)
      lines, sent = run_with(events: [completed, *Run.events.drop(1)], dashboard_report_type: "mutationScore")

      assert_equal([["Log available at: https://dashboard.test/reports/shop"], 1], [lines, sent.size])
    end
  end
end
