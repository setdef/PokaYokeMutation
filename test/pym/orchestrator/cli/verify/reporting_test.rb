# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/cli/terminal/color"
require "pym/orchestrator/cli/terminal/output"
require "pym/orchestrator/cli/terminal/streams"
require "pym/orchestrator/cli/verify/reporting"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/error"
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/json_report"
require "pym/orchestrator/reporters/live_log/report"
require "stringio"

module PokaYokeMutation
  class VerifyReportingTest < Minitest::Test
    CLI = Orchestrator::CLI
    Configure = Orchestrator::Configure
    Reporters = Orchestrator::Reporters
    private_constant(:CLI, :Configure, :Reporters)

    parallelize_me!

    # Streams that fail the test when anything asks for a stream, as building a
    # reporter does.
    class Untouched
      BUILT_TOO_SOON = "a reporter was built before the names were checked"
      private_constant(:BUILT_TOO_SOON)

      def stdout
        raise(Minitest::Assertion, BUILT_TOO_SOON)
      end

      def stderr
        raise(Minitest::Assertion, BUILT_TOO_SOON)
      end
    end

    def log
      Orchestrator::Log.new(StringIO.new)
    end

    def test_a_name_that_no_reporter_has_is_refused_before_any_reporter_is_built
      config = Configure::Config.new(scope: [], test_runner: "minitest", reporters: %w[clear-text dots])
      reporting = CLI::Verify::Reporting.new(config, "/project", env: {}, log:, session: nil)

      error = assert_raises(Configure::Error) { reporting.reporters(Untouched.new, CLI::Terminal::Color.new(false)) }

      assert_includes(error.message, 'no reporter named "dots"')
    end

    def reporters(open_report:)
      config = Configure::Config.new(scope: [], test_runner: "minitest", reporters: %w[json], open_report:)
      streams = CLI::Terminal::Streams.new(CLI::Terminal::Output.of(StringIO.new), CLI::Terminal::Output.of(StringIO.new))
      reporting = CLI::Verify::Reporting.new(config, "/project", env: {}, log:, session: :session)
      reporting.reporters(streams, CLI::Terminal::Color.new(false))
    end

    def test_with_open_report_the_reporter_that_opens_the_report_comes_before_those_that_the_option_names
      reporters = reporters(open_report: true)

      assert_equal([Reporters::LiveLog::Report, Reporters::JsonReport], reporters.map(&:class))
    end

    def test_without_open_report_no_reporter_opens_the_report
      assert_equal([Reporters::JsonReport], reporters(open_report: false).map(&:class))
    end
  end
end
