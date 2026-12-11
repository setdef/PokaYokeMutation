# frozen_string_literal: true

require_relative("../../../../support/report_building")
require_relative("../../../../support/testing/reporter_contract")
require "pym/orchestrator/reporters/live_log/report"

module PokaYokeMutation
  # Checks the report that openReport shows, with a session that records what
  # it is given: the page when the plan is ready, each result, and the end.
  class LiveLogReportTest < Minitest::Test
    Events = Orchestrator::Events
    Reporters = Orchestrator::Reporters
    private_constant(:Events, :Reporters)

    parallelize_me!

    include Testing::ReporterContract
    include ReportBuilding

    EMBEDDED = %r{\.report = (.*);\n</script>\n</body>}m
    private_constant(:EMBEDDED)

    # Stands in for PokaYokeMutation::Orchestrator::Reporters::LiveLog::Session.
    class Session
      attr_reader :pages, :lines, :refusals, :closes

      def initialize
        @pages = []
        @lines = []
        @refusals = []
        @closes = 0
      end

      def open(page)
        @pages << page
      end

      def refuse(why)
        @refusals << why
      end

      def tell(line)
        @lines << line
      end

      def close
        @closes += 1
      end
    end

    def setup
      super
      @session = Session.new
    end

    def reporter_under_test(config, root)
      Reporters::LiveLog::Report.new(config:, root:, session: @session)
    end

    def heard(events)
      Sample.create do |root|
        reporter = reporter_under_test(Sample.config, root)
        events.each { |event| reporter.call(event) }
      end
      @session
    end

    def planned
      Run.events.first(3)
    end

    def test_a_run_that_ends_at_its_plan_opens_no_page
      assert_empty(heard(Run.ended_at_plan).pages)
    end

    def test_the_page_holds_each_red_rabbit_to_run_as_pending_and_each_that_will_not_run_with_its_status
      document = JSON.parse(heard(planned).pages.first[EMBEDDED, 1])
      red_rabbits = document.dig("files", Sample::SOURCE_FILE, "mutants")

      assert_valid_report(document)
      assert_equal([%w[1 Pending], %w[3 NoCoverage]], red_rabbits.map { |each| each.values_at("id", "status") })
    end

    def test_the_page_reads_its_events_at_the_address_beside_it
      page = heard(planned).pages.first

      assert_includes(page, '<mutation-test-report-app title-postfix="Poka-Yoke Mutation" sse="events">')
    end

    def test_each_result_goes_to_the_page_as_the_report_holds_the_red_rabbit
      lines = heard(Run.events[..-2]).lines.map { |line| JSON.parse(line, symbolize_names: true) }

      assert_equal(%w[Survived Killed NoCoverage], lines.map { |line| line[:status] })
      assert_equal({ start: { line: 2, column: 44 }, end: { line: 2, column: 49 } }, lines.first[:location])
    end

    def test_the_session_closes_when_the_run_completes
      assert_equal(1, heard(Run.events).closes)
    end

    def test_the_session_closes_when_the_run_stops
      assert_equal(1, heard([*planned, Events::RunAborted.new(error: Interrupt.new)]).closes)
    end

    def run_of_file(name)
      falsely_accepted = Run.falsely_accepted.with(red_rabbit: Run.falsely_accepted.red_rabbit.with(file: name))
      sources = Events::SourcesRead.new(texts: { name => Sample::SOURCE })
      [sources, Sample.green_rabbit_test_completed, Events::PlanReady.new(runs: [], unrun: [falsely_accepted])]
    end

    def test_a_file_in_scope_whose_name_is_not_utf8_keeps_the_page_from_being_shown
      session = heard(run_of_file("lib/caf\xE9.rb".b))

      assert_equal(
        ["the name of the file \"lib/caf\\xE9.rb\" isn't valid UTF-8, and the log holds only UTF-8 text"],
        session.refusals
      )
      assert_empty(session.pages)
    end

    def test_a_test_file_whose_name_is_not_utf8_keeps_the_page_from_being_shown
      session = heard([Run.sources_read, green_rabbit_test_in_file("test/caf\xE9_test.rb".b), Run.events[2]])

      assert_includes(session.refusals.first, "\"test/caf\\xE9_test.rb\" isn't valid UTF-8")
      assert_empty(session.pages)
    end
  end
end
