# frozen_string_literal: true

require_relative("../../../../support/real_time_stand_ins")
require "pym/orchestrator/cleanup/temporary_folders"
require "pym/orchestrator/log"
require "pym/orchestrator/reporters/live_log/session"
require "stringio"

module PokaYokeMutation
  # Checks what a session of the real-time report does with a server and a
  # browser that stand in for the real ones: the files it writes, what it tells
  # the browser and standard error, and what it ends.
  class LiveLogSessionTest < Minitest::Test
    Cleanup = Orchestrator::Cleanup
    Log = Orchestrator::Log
    Reporters = Orchestrator::Reporters
    private_constant(:Cleanup, :Log, :Reporters)

    parallelize_me!

    include RealTimeStandIns

    def setup
      super
      @stderr = StringIO.new
      @folders = Cleanup::TemporaryFolders.new
      @browser = Browser.new
      @servers = server_class
      @sessions = []
    end

    def teardown
      @sessions.each(&:close)
      super
    end

    def session
      Reporters::LiveLog::Session.new(folders: @folders, log: Log.new(@stderr), browser: @browser)
        .tap { |each| @sessions << each }
    end

    def opened(servers = @servers)
      session.tap { |each| each.open("<p>report</p>", server: servers) }
    end

    def test_the_server_gets_the_page_and_a_token_of_43_characters_for_a_url
      opened
      server = @servers.started.first

      assert_equal("<p>report</p>", server.page)
      assert_match(/\A[\w-]{43}\z/, server.token)
    end

    def test_the_browser_opens_a_file_that_leads_to_the_report_with_the_token
      opened

      assert_includes(@browser.opened.first, "url=http://127.0.0.1:52344/#{@servers.started.first.token}/")
    end

    def test_a_line_gives_the_server_s_address_and_the_file_to_open_and_no_token
      opened
      line = @stderr.string

      assert(
        line.start_with?(
          "Opening the live HTML log in a browser, which gets each result from a server at " \
            "127.0.0.1:52344 until the verification ends. If no browser opens, open "
        )
      )
      assert(line.end_with?("#{File::SEPARATOR}open.html yourself.\n"))
      refute_includes(line, @servers.started.first.token)
    end

    def test_each_line_goes_to_the_server_once_it_has_started
      session = session()
      session.tell("{}")
      session.open("<p>report</p>", server: @servers)
      session.tell('{"id":"1"}')

      assert_equal(['{"id":"1"}'], @servers.started.first.lines)
    end

    def test_closing_stops_the_server_once_reaps_the_browser_s_program_and_deletes_the_folder
      session = opened
      2.times { session.close }

      assert_equal([1, 2, []], [@servers.started.first.stops, @browser.forgotten, @folders.left])
    end

    def test_a_server_that_fails_to_start_is_said_and_no_browser_opens
      opened(server_class(Unstarted))

      assert_equal(
        "pym can't open the live HTML log in a browser, because its server failed to start: it ended before it " \
          "listened. The verification goes on without it.\n",
        @stderr.string
      )
      assert_empty(@browser.opened)
      assert_empty(@folders.left)
    end

    def test_a_browser_that_cannot_be_opened_is_said_with_the_file_to_open
      @browser = Browser.new("xdg-open couldn't be run: No such file or directory - xdg-open")
      opened
      unopened = @stderr.string.lines.last

      assert(
        unopened.start_with?(
          "pym didn't open a browser: xdg-open couldn't be run: No such file or directory - " \
            "xdg-open. Open "
        )
      )
      assert(unopened.end_with?("open.html in a browser to see the log while the verification goes on.\n"))
    end

    def test_a_refusal_says_why_and_that_the_run_goes_on
      session.refuse("of a reason")

      assert_equal(
        "pym can't open the live HTML log in a browser, because of a reason. The verification goes on without it.\n",
        @stderr.string
      )
    end

    def test_the_session_of_a_command_s_environment_says_why_its_server_failed_to_start
      session = Reporters::LiveLog::Session.for({}, folders: @folders, log: Log.new(@stderr))
      session.open("<p>report</p>", server: server_class(Unstarted))

      assert_includes(@stderr.string, "it ended before it listened")
    end
  end
end
