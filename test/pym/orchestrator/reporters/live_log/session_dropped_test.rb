# frozen_string_literal: true

require_relative("../../../../support/real_time_stand_ins")
require "pym/orchestrator/cleanup/temporary_folders"
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/live_log/session"
require "stringio"

module PokaYokeMutation
  # Checks what a session does with a server that falls behind the run.
  class LiveLogSessionDroppedTest < Minitest::Test
    parallelize_me!

    include RealTimeStandIns

    def setup
      super
      @stderr = StringIO.new
      @folders = Orchestrator::Cleanup::TemporaryFolders.new
      @browser = Browser.new
      @servers = server_class(Behind)
      log = Orchestrator::Log.new(@stderr)
      @session = Orchestrator::Reporters::LiveLog::Session.new(folders: @folders, log:, browser: @browser)
      @session.open("<p>report</p>", server: @servers)
    end

    def test_a_server_that_falls_behind_is_ended_and_said_once_and_the_run_goes_on
      2.times { @session.tell("{}") }

      assert_equal(
        "pym ended the live log's server, because it fell too far behind. The page in your browser keeps " \
          "what it shows, and the verification goes on without it.\n",
        @stderr.string.lines.last
      )
    end

    def test_it_deletes_the_folder_and_reaps_the_browser_s_program_and_sends_no_more_lines
      2.times { @session.tell("{}") }
      server = @servers.started.first

      assert_equal([["{}"], 1, 1, []], [server.lines, server.stops, @browser.forgotten, @folders.left])
    end
  end
end
