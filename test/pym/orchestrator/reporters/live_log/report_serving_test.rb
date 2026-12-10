# frozen_string_literal: true

require_relative("../../../../support/report_building")
require "pym/orchestrator/cleanup/temporary_folders"
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/live_log/report"
require "pym/orchestrator/reporters/live_log/session"
require "stringio"

module PokaYokeMutation
  # Checks the report of openReport with its real server, in a process of its
  # own, and a browser that stands in for the user's: it follows the file that
  # it opens, loads the report, and listens to its events until the run ends.
  class LiveLogReportServingTest < Minitest::Test
    Cleanup = Orchestrator::Cleanup
    Log = Orchestrator::Log
    Reporters = Orchestrator::Reporters
    private_constant(:Cleanup, :Log, :Reporters)

    parallelize_me!

    include ReportBuilding

    # Opens the file as a browser does: reads where it leads, loads the report
    # there, and connects to its events.
    class Browser
      attr_reader :page

      def open(path)
        address = File.read(path)[/url=(http[^"]+)/, 1].to_s
        @page = request(address).read
        @events = request("#{address}events")
        nil
      end

      def forget
        nil
      end

      def heard
        text = +""
        while @events.wait_readable(10) && (chunk = @events.read_nonblock(65_536, exception: false)).is_a?(String)
          text << chunk
        end
        text
      ensure
        @events.close
      end

      private def request(address)
        host = address[%r{//([^/]+)/}, 1].to_s
        socket = TCPSocket.new(*host.split(":").then { |(name, port)| [name, Integer(port, 10)] })
        socket.write("GET #{address.delete_prefix("http://#{host}")} HTTP/1.1\r\nHost: #{host}\r\n\r\n")
        socket
      end
    end

    def run_with(browser)
      Sample.create do |root|
        folders = Cleanup::TemporaryFolders.new
        session = Reporters::LiveLog::Session.new(folders:, log: Log.new(StringIO.new), browser:)
        reporter = Reporters::LiveLog::Report.new(config: Sample.config, root:, session:)
        Run.events.each { |event| reporter.call(event) }
      end
    end

    def statuses(stream)
      stream.scan(/^data: (\{.*\})$/).map { |(data)| JSON.parse(data)["status"] }
    end

    def test_a_browser_gets_the_report_and_then_each_result_and_the_end_of_the_run
      browser = Browser.new
      run_with(browser)
      heard = browser.heard

      assert_includes(browser.page, "<mutation-test-report-app")
      assert_equal(%w[Survived Killed NoCoverage], statuses(heard))
      assert_includes(heard, "event: finished\ndata: null\n\n")
    end
  end
end
