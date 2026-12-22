# frozen_string_literal: true

require "minitest/mock"
require "timeout"
require_relative("../../../../support/dashboard_requests")

module PokaYokeMutation
  # Checks the request against a dashboard on the loopback address: what it
  # sends, what it says before it sends, and that it ends within its time limit
  # and never prints the key.
  #
  # This class runs serially because its tests replace `Timeout.timeout` and `Net::HTTP.start`, which every thread
  # shares.
  class DashboardUploadTest < Minitest::Test
    Log = Orchestrator::Log
    private_constant(:Log)

    include DashboardRequests

    def test_puts_the_body_with_the_key_and_gives_the_href_of_the_answer
      href = upload.call(url("ok"), BODY)
      request = requests("ok").first

      assert_equal(
        ["https://dashboard.test/reports/shop", "PUT", KEY, "application/json", BODY],
        [href, request.verb, request.headers[:"x-api-key"], request.headers[:"content-type"], request.body]
      )
    end

    def test_records_a_body_beyond_ascii_and_lists_it_to_the_requests_that_follow
      body = %({"mutationScore":42.5,"emoji":"\u{1F9EC}"})
      upload.call(url("ok"), body)
      upload.call(url("ok"), BODY)

      assert_equal([body, BODY], requests("ok").map(&:body))
    end

    def test_names_itself_in_the_user_agent
      upload.call(url("ok"), BODY)

      assert_equal("pym/#{PokaYokeMutation::VERSION}", requests("ok").first.headers[:"user-agent"])
    end

    def test_says_what_it_is_about_to_do_before_the_request_whatever_the_log_level
      lines = []
      stream = Object.new
      stream.define_singleton_method(:puts) { |line| lines << line }
      upload(log: Log.new(stream, "off")).call(url("ok"), BODY)

      assert_equal([announcement], lines)
    end

    def test_leaves_the_user_and_the_password_of_the_address_out_of_what_it_says
      upload(log: Log.new(@err = StringIO.new)).call(url("ok").sub("http://", "http://ada:hunter2@"), BODY)

      assert_equal(
        "Sending the log to the dashboard: PUT #{url('ok')} (#{BODY.bytesize} bytes, " \
          "with a time limit of 180 seconds).\n",
        @err.string
      )
    end

    def test_sends_nothing_without_a_usable_key
      messages = [nil, "", "two\nlines"].map { |key| failure(url("ok"), key:) }
      message = "The STRYKER_DASHBOARD_API_KEY environment variable has no API key, or the key holds a control " \
        "character, such as a line break, or a character outside ASCII."

      assert_equal([[message] * 3, []], [messages, requests("ok")])
    end

    def test_gives_the_request_a_time_limit_of_180_seconds_in_all_and_for_each_wait
      limits = []
      timeout = -> (seconds, &block) { (limits << seconds) && block.call }
      waits = []
      message = Timeout.stub(:timeout, timeout) { failure_at_the_limit(waits:) }

      assert_equal(
        [[180], [180, 180, 180], "The dashboard didn't finish answering PUT #{url('ok')} within 180 seconds."],
        [limits, waits, message]
      )
    end

    def test_a_dashboard_that_cannot_be_reached_is_a_failure
      address = "http://#{FakeDashboard::LOOPBACK}:#{FakeDashboard.unused_port}/p/v"

      assert_match(/\APUT #{Regexp.escape(address)} failed: Errno::\w+: /, failure(address))
    end

    def test_an_answer_that_isnt_http_is_a_failure
      assert_match(/\APUT #{Regexp.escape(url('nonsense'))} failed: Net::HTTP\w+: /, failure(url("nonsense")))
    end

    def test_a_url_that_isnt_one_is_a_failure
      assert_match(%r{\Ahttp://dashboard\.test/a b isn't a URL: }, failure("http://dashboard.test/a b"))
    end

    def test_never_prints_the_key
      seen = %w[unauthorized error limit].flat_map do |scenario|
        log = Log.new(@err = StringIO.new)
        [((scenario == "limit") ? failure_at_the_limit(log:) : failure(url(scenario), log:)), @err.string]
      end

      assert_equal(6, seen.size)
      refute(seen.any? { |text| text.include?(KEY) })
    end

    # The failure of a request whose wait ends at the time limit, which a stand-in
    # for Net::HTTP.start gives at once instead of after 3 minutes.
    def failure_at_the_limit(waits: [], **)
      start = lambda do |*, **timeouts|
        waits.push(*timeouts.values_at(:open_timeout, :read_timeout, :write_timeout))
        raise(Net::ReadTimeout)
      end
      Net::HTTP.stub(:start, start) { failure(url("ok"), **) }
    end
  end
end
