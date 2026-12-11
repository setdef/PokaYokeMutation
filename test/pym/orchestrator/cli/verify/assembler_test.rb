# frozen_string_literal: true

require_relative("../../../../support/shipped_pipeline")
require "minitest/mock"
require "pym/orchestrator/cleanup/left_folders"
require "pym/orchestrator/cli/terminal/color"
require "pym/orchestrator/cli/terminal/streams"
require "pym/orchestrator/cli/verify/assembler"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/events/run_completed"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/fresh_processes"
require "pym/orchestrator/reporters/clear_text/report"
require "pym/orchestrator/reporters/html_report"
require "pym/orchestrator/reporters/json_report"
require "pym/orchestrator/reporters/progress"
require "pym/shared_kernel/generic/processes/pulse"
require "stringio"
require "tmpdir"

module PokaYokeMutation
  # Checks how the command builds a run for the system it is on: which
  # isolation adapters and reporters it hands the pipeline, and what it
  # refuses before any file is read.
  #
  # This class runs serially because its tests replace
  # `PokaYokeMutation::Orchestrator::Isolation::RunFolders.new`, which every thread
  # shares.
  class VerifyAssemblerTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    private_constant(:Reporters)

    include ShippedPipeline

    def test_the_templates_that_only_the_default_matches_are_left_out_of_the_patterns_the_pipeline_gets
      Dir.mktmpdir do |root|
        File.write(File.join(root, "a.erb"), "")
        streams = streams_of(StringIO.new, stderr = StringIO.new)
        assembler = assembler_in(root)
        assembler.call(config(scope: %w[*.erb], reporters: []), streams, Orchestrator::CLI::Terminal::Color.new(false))

        assert_equal(
          [%w[*.erb !**/*.[eE][rR][bB]], true],
          [ShippedPipeline::Verification.config.scope, stderr.string.start_with?("Warning: ")]
        )
      end
    end

    def test_the_log_level_decides_whether_the_warning_for_the_left_out_templates_is_written
      written = %w[warn error].map do |log_level|
        Dir.mktmpdir do |root|
          File.write(File.join(root, "a.erb"), "")
          streams = streams_of(StringIO.new, stderr = StringIO.new)
          assembler = assembler_in(root)
          assembler.call(config(scope: %w[*.erb], reporters: [], log_level:), streams, Orchestrator::CLI::Terminal::Color.new(false))
          stderr.string.start_with?("Warning: ")
        end
      end

      assert_equal([true, false], written)
    end

    def test_the_pipeline_gets_a_log_of_standard_error_for_the_warnings_of_its_stages
      stderr = StringIO.new
      run_with(reporters: [], stderr:)
      ShippedPipeline::Verification.log.warn("lib/a.rb:1: warning: ...")

      assert_equal("lib/a.rb:1: warning: ...\n", stderr.string)
    end

    def test_the_log_that_the_pipeline_gets_writes_the_messages_that_log_level_lets_through
      stderr = StringIO.new
      run_with(reporters: [], stderr:, log_level: "warn")
      ShippedPipeline::Verification.log.info("The dry run found no test, ...")
      ShippedPipeline::Verification.log.warn("lib/a.rb:1: warning: ...")

      assert_equal("lib/a.rb:1: warning: ...\n", stderr.string)
    end

    def test_the_pipeline_runs_in_the_project_and_its_miss_rate_is_the_runs
      assert_equal([75.0, "/project"], [run_with(reporters: []), ShippedPipeline::Verification.built.first.root])
    end

    def test_where_the_system_forks_the_runtime_red_rabbits_fork_and_the_static_red_rabbits_get_fresh_processes
      run_with(reporters: [])
      adapters = Dir.mktmpdir { |cache| ShippedPipeline::Verification.built[1].for(cache, SharedKernel::Generic::Processes::Pulse.silent).map(&:class) }

      assert_equal([Orchestrator::Isolation::ForkPerRun, Orchestrator::Isolation::FreshProcesses], adapters)
    end

    def test_where_the_system_has_no_fork_the_green_rabbit_test_and_every_red_rabbit_get_fresh_processes
      run_with(forks: false, reporters: [])
      adapters = Dir.mktmpdir { |cache| ShippedPipeline::Verification.built[1].for(cache, SharedKernel::Generic::Processes::Pulse.silent).map(&:class) }

      assert_equal([Orchestrator::Isolation::FreshProcesses, Orchestrator::Isolation::FreshProcesses], adapters)
    end

    def test_the_folders_of_the_adapters_report_a_folder_they_leave_to_the_log_of_the_run
      stderr = StringIO.new
      logs = []
      place = -> (log:, **) { logs << log }
      Orchestrator::Isolation::RunFolders.stub(:new, place) { run_with(forks: false, reporters: [], stderr:, log_level: "warn") }
      logs.each { |log| log.warn("Left the folder ...") }

      assert_equal("Left the folder ...\n", stderr.string)
    end

    def test_each_reporter_is_built_once_in_the_order_the_option_names_them
      run_with(reporters: %w[json clear-text json])

      reporters = [Reporters::JsonReport, Reporters::ClearText::Report, Orchestrator::Cleanup::LeftFolders]

      assert_equal(reporters, ShippedPipeline::Verification.built.last.map(&:class))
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

      reporters = [Reporters::ClearText::Report, Reporters::Progress, Reporters::HtmlReport, Orchestrator::Cleanup::LeftFolders]

      assert_equal(reporters, ShippedPipeline::Verification.built.last.map(&:class))
      assert_empty(stderr.string)
    end

    def test_a_test_runner_that_does_not_exist_stops_the_run_with_the_names_of_those_that_do
      error = assert_raises(Orchestrator::Configure::Error) { run_with(test_runner: "cucumber", reporters: []) }

      assert_equal(
        'pym has no test runner named "cucumber". The test-runner option takes "minitest" and "rspec".',
        error.message
      )
    end

    def test_three_names_or_more_are_listed_with_commas
      assert_equal('"a", "b", or "c"', Orchestrator::CLI::Choice.listed(%w[a b c], "or"))
    end
  end
end
