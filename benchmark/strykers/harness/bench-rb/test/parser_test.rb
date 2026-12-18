# frozen_string_literal: true

require "test_helper"

describe "ipv4?" do
  it "recognizes four dotted numbers" do
    assert Logsum.ipv4?("10.0.0.1")
    refute Logsum.ipv4?("10.0.0")
    refute Logsum.ipv4?("example.com")
  end
end

describe "parse_host" do
  it "returns an IPv4 address unchanged" do
    assert_equal "203.0.113.5", Logsum.parse_host("203.0.113.5")
    assert_equal "255.255.255.255", Logsum.parse_host("255.255.255.255")
  end

  %w[256.0.0.1 1.256.0.1 1.1.256.1 1.1.1.256].each do |text|
    it "rejects the address #{text}" do
      raises_with(LogParseError, "bad address \"#{text}\"") { Logsum.parse_host(text) }
    end
  end

  it "lowercases a host name" do
    assert_equal "web-1.example.com", Logsum.parse_host("Web-1.Example.COM")
    assert_equal "a", Logsum.parse_host("a")
  end

  ["-bad", "bad-", "ba_d", "ba d", ".x", "x."].each do |text|
    it "rejects the host #{text.inspect}" do
      raises_with(LogParseError, "bad host \"#{text}\"") { Logsum.parse_host(text) }
    end
  end
end

describe "dash_to_empty" do
  it "turns a lone dash into an empty string" do
    assert_equal "", Logsum.dash_to_empty("-")
    assert_equal "alice", Logsum.dash_to_empty("alice")
    assert_equal "--", Logsum.dash_to_empty("--")
  end
end

describe "parse_status" do
  it "accepts 100 through 599" do
    assert_equal 100, Logsum.parse_status("100")
    assert_equal 404, Logsum.parse_status("404")
    assert_equal 599, Logsum.parse_status("599")
  end

  it "rejects 099 and 600" do
    raises_with(LogParseError, "status 99 is outside 100 to 599") { Logsum.parse_status("099") }
    raises_with(LogParseError, "status 600 is outside 100 to 599") { Logsum.parse_status("600") }
  end
end

describe "parse_bytes" do
  it "reads a count and treats a dash as zero" do
    assert_equal 2326, Logsum.parse_bytes("2326")
    assert_equal 0, Logsum.parse_bytes("0")
    assert_equal 0, Logsum.parse_bytes("-")
  end
end

describe "strip_query" do
  it "cuts the path at the question mark" do
    assert_equal "/a", Logsum.strip_query("/a?b=1")
    assert_equal "/a", Logsum.strip_query("/a")
    assert_equal "/", Logsum.strip_query("/?x")
  end
end

describe "parse_request" do
  it "splits method, path, and protocol" do
    assert_equal({ method: "GET", path: "/a/b", protocol: "HTTP/1.1" }, Logsum.parse_request("GET /a/b?c=1 HTTP/1.1"))
    assert_equal({ method: "OPTIONS", path: "*", protocol: "HTTP/2" }, Logsum.parse_request("OPTIONS * HTTP/2"))
  end

  it "accepts every known method" do
    Logsum::METHODS.each do |method|
      assert_equal method, Logsum.parse_request("#{method} / HTTP/1.0")[:method]
    end
  end

  it "rejects text that is not a request" do
    raises_with(LogParseError, 'bad request "-"') { Logsum.parse_request("-") }
    assert_raises(LogParseError) { Logsum.parse_request("get / HTTP/1.1") }
    assert_raises(LogParseError) { Logsum.parse_request("GET / HTTP/1.1 extra") }
  end

  it "rejects an unknown method" do
    raises_with(LogParseError, 'unknown method "BREW"') { Logsum.parse_request("BREW / HTTP/1.1") }
  end

  it "rejects a path that does not start with a slash" do
    raises_with(LogParseError, 'bad path "index.html"') { Logsum.parse_request("GET index.html HTTP/1.1") }
  end
end

describe "parse_line" do
  it "parses a whole line" do
    expected = LogEntry.new(
      line_number: 7,
      host: "203.0.113.5",
      user: "alice",
      timestamp: stamp,
      method: "GET",
      path: "/index.html",
      protocol: "HTTP/1.1",
      status: 200,
      bytes: 2326,
      referer: "https://Example.com/start",
      agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
      seconds: 0.123
    )
    assert_equal expected, Logsum.parse_line(log_line, 7)
  end

  it "turns dashes into empty fields" do
    parsed = Logsum.parse_line(log_line(user: "-", bytes: "-", referer: "-", agent: "-"), 1)
    assert_equal "", parsed.user
    assert_equal 0, parsed.bytes
    assert_equal "", parsed.referer
    assert_equal "", parsed.agent
  end

  it "reads a whole number of seconds" do
    assert_equal 2, Logsum.parse_line(log_line(seconds: "2"), 1).seconds
  end

  it "rejects a line in another format" do
    raises_with(LogParseError, "line does not match the access-log format") { Logsum.parse_line("hello", 1) }
    assert_raises(LogParseError) { Logsum.parse_line(log_line(seconds: "fast"), 1) }
    assert_raises(LogParseError) { Logsum.parse_line(log_line(status: "20"), 1) }
    assert_raises(LogParseError) { Logsum.parse_line(log_line + " extra", 1) }
  end

  it "passes on the error of a field" do
    raises_including('bad address "300.1.1.1"') { Logsum.parse_line(log_line(host: "300.1.1.1"), 1) }
    raises_including("unknown month") { Logsum.parse_line(log_line(time: "10/Foo/2025:13:55:36 +0000"), 1) }
    raises_including("unknown method") { Logsum.parse_line(log_line(request: "BREW / HTTP/1.1"), 1) }
    raises_including("status 999") { Logsum.parse_line(log_line(status: "999"), 1) }
  end
end

describe "blank? and comment?" do
  it "finds blank lines" do
    assert Logsum.blank?("")
    assert Logsum.blank?("  \t")
    refute Logsum.blank?(" x ")
  end

  it "finds comment lines" do
    assert Logsum.comment?("# note")
    refute Logsum.comment?(" # note")
  end
end

describe "parse_lines" do
  it "collects entries and errors, numbering lines from 1" do
    result = Logsum.parse_lines([log_line, "", "# comment", "garbage", log_line(status: "404")])
    assert_equal [[1, 200], [5, 404]], result[:entries].map { |e| [e.line_number, e.status] }
    assert_equal [LineError.new(line_number: 4, message: "line does not match the access-log format")], result[:errors]
  end

  it "passes on an error that is not a parse error" do
    parse = ->(_line, _line_number) { raise TypeError, "boom" }
    raises_including("boom") { Logsum.parse_lines([log_line], parse) }
  end

  it "returns nothing for no lines" do
    assert_equal({ entries: [], errors: [] }, Logsum.parse_lines([]))
  end
end
