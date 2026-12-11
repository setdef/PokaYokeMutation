# frozen_string_literal: true

require_relative("../../../support/testing/reporter_contract")
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/unwritten_logs"
require "stringio"

module PokaYokeMutation
  # Checks the line that names the reporters that wrote no log, and the
  # verifications that get no such line.
  class UnwrittenLogsTest < Minitest::Test
    parallelize_me!

    include Testing::ReporterContract

    Run = Testing::ReporterContract::SampleRun
    private_constant(:Run)

    def reporter_under_test(_config, _root)
      Orchestrator::Reporters::UnwrittenLogs.new(%w[json], Orchestrator::Log.new(StringIO.new))
    end

    def said(*names, events: Run.ended_at_plan, level: "info")
      stream = StringIO.new
      reporter = Orchestrator::Reporters::UnwrittenLogs.new(names, Orchestrator::Log.new(stream, level))
      events.each { |event| reporter.call(event) }
      stream.string
    end

    def test_names_the_one_reporter_that_wrote_no_log
      assert_equal(
        "As green-rabbit-test-only is on, pym didn't write the log of the html reporter.\n",
        said("clear-text", "progress", "html")
      )
    end

    def test_names_each_of_several_once_in_the_order_of_the_option
      assert_equal(
        "As green-rabbit-test-only is on, pym didn't write the logs of the html, json, and dashboard reporters.\n",
        said("html", "json", "clear-text", "html", "dashboard")
      )
    end

    def test_says_nothing_when_every_reporter_wrote_its_log
      assert_empty(said("clear-text", "progress"))
    end

    def test_says_nothing_of_a_whole_run
      assert_empty(said("html", events: Run.events))
    end

    def test_is_a_log_message_at_info
      assert_empty(said("html", level: "warn"))
    end
  end
end
