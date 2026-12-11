# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "pym/orchestrator/cleanup/left_folders"
require "pym/orchestrator/reporters/json_report"
require "pym/orchestrator/reporters/live_log/report"
require "pym/orchestrator/reporters/unwritten_logs"

module PokaYokeMutation
  # Checks the reporter that the command adds for openReport.
  #
  # This class runs serially because its tests read what
  # `ShippedPipeline::Verification` records, which every thread shares.
  class VerifyAssemblerOpenReportTest < Minitest::Test
    include ShippedPipeline

    def test_with_open_report_the_reporter_that_opens_the_report_comes_first
      run_with(reporters: %w[json], open_report: true)

      reporters = [
        Orchestrator::Reporters::LiveLog::Report,
        Orchestrator::Reporters::JsonReport,
        Orchestrator::Reporters::UnwrittenLogs,
        Orchestrator::Cleanup::LeftFolders,
      ]

      assert_equal(reporters, ShippedPipeline::Verification.built.last.map(&:class))
    end

    def test_without_open_report_the_pipeline_gets_the_reporters_that_the_option_names_and_then_its_two_listeners
      run_with(reporters: %w[json])

      assert_equal(
        [
          Orchestrator::Reporters::JsonReport,
          Orchestrator::Reporters::UnwrittenLogs,
          Orchestrator::Cleanup::LeftFolders,
        ],
        ShippedPipeline::Verification.built.last.map(&:class)
      )
    end
  end
end
