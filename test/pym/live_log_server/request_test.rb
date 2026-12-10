# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/live_log_server/request"

module PokaYokeMutation
  # Checks how the report's server reads the head of a request, and which
  # requests it refuses before it looks at the path.
  class LiveLogServerRequestTest < Minitest::Test
    parallelize_me!

    Request = LiveLogServer::Request
    HOST = "127.0.0.1:4242"
    private_constant(:Request, :HOST)

    def request(verb: "GET", host: HOST, origin: nil)
      head = "#{verb} /t0k3n/ HTTP/1.1"
      head += "\r\nHost: #{host}" if host
      head += "\r\nOrigin: #{origin}" if origin
      Request.parse(head)
    end

    def test_it_reads_the_verb_the_target_and_each_field_by_its_name_in_lowercase
      parsed = Request.parse("GET /a/events HTTP/1.1\r\nHost: #{HOST}\r\nOrigin:  http://#{HOST} ")

      assert_equal(
        ["GET", "/a/events", HOST, "http://#{HOST}"],
        [parsed.verb, parsed.target, parsed.host, parsed.origin]
      )
    end

    def test_a_request_with_no_origin_has_none
      assert_nil(Request.parse("GET / HTTP/1.0\r\nHost: x").origin)
    end

    def test_a_head_whose_first_line_is_no_request_line_is_nothing
      ["", "GET /", "GET / SPDY/3", "get / HTTP/1.1", "GET relative HTTP/1.1"].each do |head|
        assert_nil(Request.parse(head), head)
      end
    end

    def test_a_field_with_no_colon_has_an_empty_value
      assert_equal("", Request.parse("GET / HTTP/1.1\r\nHost").host)
    end

    def test_a_get_for_the_address_from_no_origin_or_its_own_is_not_refused
      assert_nil(request.refusal(HOST))
      assert_nil(request(origin: "http://#{HOST}").refusal(HOST))
    end

    def test_a_verb_other_than_get_is_not_allowed
      assert_equal("405 Method Not Allowed", request(verb: "POST").refusal(HOST))
    end

    def test_a_host_other_than_the_address_is_forbidden
      [
        "localhost:4242",
        "attacker.example:4242",
        HOST.sub("4242", "80"),
        HOST.delete_suffix(":4242"),
        nil,
      ].each do |host|
        assert_equal("403 Forbidden", request(host:).refusal(HOST), host.inspect)
      end
    end

    def test_an_origin_other_than_the_page_s_own_is_forbidden
      ["https://attacker.example", "null", "http://localhost:4242", "http://#{HOST}/"].each do |origin|
        assert_equal("403 Forbidden", request(origin:).refusal(HOST), origin)
      end
    end
  end
end
