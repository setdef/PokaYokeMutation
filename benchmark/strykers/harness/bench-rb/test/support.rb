# frozen_string_literal: true

require_relative "../lib/cli"

Timestamp = Logsum::Timestamp
LogEntry = Logsum::LogEntry
LineError = Logsum::LineError
Filters = Logsum::Filters
Options = Logsum::Options
Count = Logsum::Count
Rate = Logsum::Rate
Timing = Logsum::Timing
Session = Logsum::Session
Latency = Logsum::Latency
Summary = Logsum::Summary
Table = Logsum::Table
LogParseError = Logsum::LogParseError
UsageError = Logsum::UsageError

module Support
  module_function

  def stamp(**overrides)
    Timestamp.new(**{ year: 2025, month: 10, day: 10, hour: 13, minute: 55, second: 36 }, **overrides)
  end

  def entry(**overrides)
    LogEntry.new(
      **{
        line_number: 1,
        host: "203.0.113.5",
        user: "",
        timestamp: stamp,
        method: "GET",
        path: "/index.html",
        protocol: "HTTP/1.1",
        status: 200,
        bytes: 1000,
        referer: "",
        agent: "",
        seconds: 0.1
      },
      **overrides
    )
  end

  def log_line(**overrides)
    parts = {
      host: "203.0.113.5",
      ident: "-",
      user: "alice",
      time: "10/Oct/2025:13:55:36 +0000",
      request: "GET /index.html?x=1 HTTP/1.1",
      status: "200",
      bytes: "2326",
      referer: "https://Example.com/start",
      agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
      seconds: "0.123"
    }.merge(overrides)
    "#{parts[:host]} #{parts[:ident]} #{parts[:user]} [#{parts[:time]}] \"#{parts[:request]}\" " \
      "#{parts[:status]} #{parts[:bytes]} \"#{parts[:referer]}\" \"#{parts[:agent]}\" #{parts[:seconds]}"
  end

  def options(**overrides)
    result = Logsum.default_options
    result.file = "access.log"
    overrides.each { |name, value| result[name] = value }
    result
  end

  def latency(**overrides)
    Latency.new(**{ count: 0, min: 0, mean: 0, p50: 0, p90: 0, p99: 0, max: 0 }, **overrides)
  end

  def summary(**overrides)
    Summary.new(
      **{
        total: 0,
        bytes: 0,
        statuses: [],
        classes: [],
        methods: [],
        paths: [],
        hosts: [],
        agents: [],
        systems: [],
        buckets: [],
        weekdays: [],
        kinds: [],
        referers: [],
        bandwidth: [],
        peaks: [],
        rates: [],
        sessions: [],
        timings: [],
        latency: latency,
        slowest: [],
        largest: [],
        errors: []
      },
      **overrides
    )
  end

  def raises_with(error_class, message, &block)
    error = assert_raises(error_class, &block)
    assert_equal message, error.message
  end

  def raises_including(text, error_class = StandardError, &block)
    error = assert_raises(error_class, &block)
    assert_includes error.message, text
  end
end

class Minitest::Spec
  include Support
end
