# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/live_log_server/request"
require "pym/live_log_server/site"
require "pym/shared_kernel/protocol/live_log_link/loopback"
require "pym/shared_kernel/protocol/live_log_link/token"

module PokaYokeMutation
  # Checks what the report's server answers to each request: the page and its
  # events only for the token, the host, and the origin of the run's own page.
  class LiveLogServerSiteTest < Minitest::Test
    Token = SharedKernel::Protocol::LiveLogLink::Token
    private_constant(:Token)

    parallelize_me!

    TOKEN = "s3cr3t-t0k3n"
    HOST = "#{SharedKernel::Protocol::LiveLogLink::LOOPBACK}:4242".freeze
    private_constant(:TOKEN, :HOST)

    # Stands in for a browser's connection: records the answer, or that it
    # listens to the events.
    class Connection
      attr_reader :answered

      def answer(bytes)
        @answered = bytes
        nil
      end

      def queue(bytes)
        @answered = bytes
        nil
      end

      def listen
        nil
      end
    end

    def site
      LiveLogServer::Site.new(token: Token.new(TOKEN), host: HOST, page: "<p>café</p>")
    end

    def answer(target, verb: "GET", host: HOST, origin: nil)
      head = "#{verb} #{target} HTTP/1.1"
      head += "\r\nHost: #{host}" if host
      head += "\r\nOrigin: #{origin}" if origin
      answered(LiveLogServer::Request.parse(head))
    end

    def answered(request)
      connection = Connection.new
      site.answer(request, connection)
      connection.answered
    end

    def status(answer)
      answer[%r{\AHTTP/1\.1 (\d+)}, 1]
    end

    def test_the_page_is_at_the_token_with_its_length
      page = answer("/#{TOKEN}/")

      assert_equal("200", status(page))
      assert_includes(page, "Content-Length: 12\r\n")
      assert(page.end_with?("\r\n\r\n<p>café</p>".b))
    end

    def test_the_page_is_html_that_asks_the_browser_to_send_no_referrer
      page = answer("/#{TOKEN}/")

      assert_includes(page, "Content-Type: text/html; charset=utf-8\r\n")
      assert_includes(page, "Referrer-Policy: no-referrer\r\n")
    end

    def test_no_answer_lets_a_page_of_another_origin_read_it
      refute_match(/Access-Control/i, answer("/#{TOKEN}/"))
    end

    def test_no_answer_to_a_request_for_the_events_lets_a_page_of_another_origin_read_it
      refute_match(/Access-Control/i, answer("/#{TOKEN}/events"))
    end

    def test_the_events_are_at_the_token_and_their_answer_is_a_stream
      assert(answer("/#{TOKEN}/events").start_with?("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n"))
    end

    def test_the_page_and_the_events_take_the_origin_of_the_page_itself
      assert_equal("200", status(answer("/#{TOKEN}/events", origin: "http://#{HOST}")))
    end

    def test_any_other_target_is_not_found
      ["/", "/#{TOKEN}", "/#{TOKEN}/events/", "/#{TOKEN}x/", "/#{TOKEN.chop}/", "/x/#{TOKEN}/", "/favicon.ico"]
        .each { |target| assert_equal("404", status(answer(target)), target) }
    end

    def test_the_events_are_not_found_without_the_token
      ["/events", "/x/events"].each { |target| assert_equal("404", status(answer(target)), target) }
    end

    def test_a_request_that_the_request_refuses_gets_its_refusal
      assert_equal("403", status(answer("/#{TOKEN}/events", host: "attacker.example:4242")))
    end

    def test_a_head_that_is_no_request_is_bad
      assert_equal("400", status(answered(nil)))
    end

    def test_every_refusal_has_no_body_and_closes_the_connection
      assert(answer("/").end_with?("Content-Length: 0\r\nConnection: close\r\n\r\n"))
    end
  end
end
