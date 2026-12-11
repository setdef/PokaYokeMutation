# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "pym/orchestrator/cleanup/left_folders"
require "pym/orchestrator/configure/error"
require "pym/orchestrator/events/run_completed"
require "pym/orchestrator/events/run_ended_at_plan"
require "pym/orchestrator/reporters/clear_text/report"
require "pym/orchestrator/reporters/html_report"
require "pym/orchestrator/reporters/json_report"
require "pym/orchestrator/reporters/progress"
require "pym/orchestrator/reporters/unwritten_logs"
require "stringio"

module PokaYokeMutation
  # Checks which reporters the command hands the pipeline, and what each writes
  # to.
  #
  # This class runs serially because its tests read what
  # `ShippedPipeline::Verification` records, which every thread shares.
  class VerifyAssemblerReportersTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    # What hears every verification, after the reporters that the option names.
    LISTENERS = [Reporters::UnwrittenLogs, Orchestrator::Cleanup::LeftFolders].freeze
    private_constant(:Reporters, :LISTENERS)

    include ShippedPipeline

    def built
      ShippedPipeline::Verification.built.last.map(&:class)
    end

    def test_each_reporter_is_built_once_in_the_order_the_option_names_them
      run_with(reporters: %w[json clear-text json])

      assert_equal([Reporters::JsonReport, Reporters::ClearText::Report, *LISTENERS], built)
    end

    def test_the_line_of_the_logs_not_written_goes_to_the_log_of_the_run
      stderr = StringIO.new
      run_with(reporters: %w[json], stderr:)
      ShippedPipeline::Verification.built.last.each { |each| each.call(Orchestrator::Events::RunEndedAtPlan.new(results: [])) }

      assert_equal("As green-rabbit-test-only is on, pym didn't write the log of the json reporter.\n", stderr.string)
    end

    def test_the_clear_text_reporter_writes_to_standard_output_with_color_when_it_is_a_terminal
      terminal = Terminal.new
      file = StringIO.new
      [terminal, file].each do |stdout|
        run_with(reporters: ["clear-text"], stdout:)
        ShippedPipeline::Verification.built.last.first.call(Orchestrator::Events::RunCompleted.new(results: []))
      end

      assert_equal([true, false], [terminal.string.include?("\e[90m"), file.string.include?("\e[")])
    end

    def test_a_reporter_that_the_gem_does_not_have_stops_the_run_with_the_names_of_those_it_has
      error = assert_raises(Orchestrator::Configure::Error) { run_with(reporters: %w[clear-text dots tap], given: [:reporters]) }

      assert_equal(
        'pym has no reporter named "dots" or "tap". ' \
          'The reporters option takes "clear-text", "progress", "json", "html", and "dashboard".',
        error.message
      )
    end

    def test_the_default_reporters_are_all_built_and_give_no_warning
      stderr = StringIO.new
      run_with(reporters: %w[clear-text progress html], stderr:)

      assert_equal([Reporters::ClearText::Report, Reporters::Progress, Reporters::HtmlReport, *LISTENERS], built)
      assert_empty(stderr.string)
    end
  end
end
