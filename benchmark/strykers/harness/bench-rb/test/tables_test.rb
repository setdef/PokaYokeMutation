# frozen_string_literal: true

require "test_helper"

COUNTS = [
  Count.new(key: "a", count: 6),
  Count.new(key: "b", count: 3),
  Count.new(key: "c", count: 1)
].freeze

describe "count_table" do
  it "lists keys, counts, shares, and a chart" do
    assert_equal(
      Table.new(
        name: "path",
        title: "Requests by path",
        headers: %w[key requests share chart],
        rows: [
          ["a", "6", "60.0%", "####################"],
          ["b", "3", "30.0%", "##########"],
          ["c", "1", "10.0%", "###"]
        ]
      ),
      Logsum.count_table("path", COUNTS, 10, 10, 1)
    )
  end

  it "shows only the first rows up to the limit" do
    assert_equal %w[a b], Logsum.count_table("path", COUNTS, 10, 2, 1).rows.map { |r| r[0] }
  end

  it "hides rows below the minimum count, before the limit" do
    assert_equal %w[a b], Logsum.count_table("path", COUNTS, 10, 5, 3).rows.map { |r| r[0] }
    assert_equal %w[a], Logsum.count_table("path", COUNTS, 10, 1, 3).rows.map { |r| r[0] }
  end

  it "scales the chart to the rows shown" do
    assert_equal "###", Logsum.count_table("path", COUNTS, 10, 5, 1).rows[2][3]
    assert_equal "#" * 20, Logsum.count_table("path", [Count.new(key: "x", count: 1)], 1, 5, 1).rows[0][3]
  end

  it "handles no rows" do
    assert_equal [], Logsum.count_table("path", [], 0, 5, 1).rows
  end
end

describe "status_table" do
  it "adds the text of each status" do
    table = Logsum.status_table([Count.new(key: "404", count: 1), Count.new(key: "418", count: 1)], 2, 5, 1)
    assert_equal "status", table.name
    assert_equal ["404 Not Found", "418"], table.rows.map { |r| r[0] }
  end
end

describe "request_text" do
  it "joins method and path" do
    assert_equal "POST /x", Logsum.request_text(entry(method: "POST", path: "/x"))
  end
end

describe "slow_table and large_table" do
  let(:entries) { [entry(line_number: 4, seconds: 2.5, bytes: 2048, status: 500, method: "POST", path: "/x")] }

  it "lists the slow requests" do
    assert_equal(
      Table.new(
        name: "slow",
        title: "Slowest requests",
        headers: %w[line time request status],
        rows: [["4", "2.50 s", "POST /x", "500"]]
      ),
      Logsum.slow_table(entries)
    )
  end

  it "lists the large responses" do
    assert_equal(
      Table.new(
        name: "large",
        title: "Largest responses",
        headers: %w[line size request status],
        rows: [["4", "2.0 KiB", "POST /x", "500"]]
      ),
      Logsum.large_table(entries)
    )
  end
end

describe "latency_table" do
  it "lists each statistic" do
    table = Logsum.latency_table(latency(min: 0.001, mean: 0.1, p50: 0.2, p90: 0.5, p99: 1, max: 2))
    assert_equal "latency", table.name
    assert_equal "Response time", table.title
    assert_equal %w[statistic time], table.headers
    assert_equal(
      [
        ["min", "1 ms"],
        ["mean", "100 ms"],
        ["p50", "200 ms"],
        ["p90", "500 ms"],
        ["p99", "1.00 s"],
        ["max", "2.00 s"]
      ],
      table.rows
    )
  end
end

describe "error_table" do
  it "lists the first problems up to the limit" do
    errors = [
      LineError.new(line_number: 3, message: "one"),
      LineError.new(line_number: 5, message: "two")
    ]
    assert_equal(
      Table.new(
        name: "errors",
        title: "Lines that did not parse",
        headers: %w[line problem],
        rows: [["3", "one"]]
      ),
      Logsum.error_table(errors, 1)
    )
    assert_equal 2, Logsum.error_table(errors, 5).rows.length
  end
end

describe "bandwidth_table" do
  it "shows bytes and their share of the total" do
    assert_equal(
      Table.new(
        name: "bandwidth",
        title: "Bytes sent by path",
        headers: %w[key bytes share],
        rows: [["/a", "1.5 KiB", "75.0%"]]
      ),
      Logsum.bandwidth_table([Count.new(key: "/a", count: 1536), Count.new(key: "/b", count: 512)], 2048, 1)
    )
  end
end

describe "rate_table" do
  it "shows requests, failures, and the failure rate" do
    assert_equal(
      Table.new(
        name: "errorrate",
        title: "Server errors by time",
        headers: %w[key requests failures rate],
        rows: [["k", "4", "1", "25.0%"]]
      ),
      Logsum.rate_table(
        [Rate.new(key: "k", total: 4, failures: 1), Rate.new(key: "l", total: 1, failures: 0)],
        1
      )
    )
  end
end

describe "timing_table" do
  it "shows the mean and maximum time" do
    assert_equal(
      Table.new(
        name: "avgtime",
        title: "Slowest paths on average",
        headers: %w[key requests mean max],
        rows: [["/a", "2", "500 ms", "1.00 s"]]
      ),
      Logsum.timing_table(
        [Timing.new(key: "/a", requests: 2, mean: 0.5, max: 1), Timing.new(key: "/b", requests: 1, mean: 0, max: 0)],
        1
      )
    )
  end
end

describe "session_table" do
  it "shows host, requests, start, and length" do
    sessions = [Session.new(host: "h", requests: 3, first: stamp, start: 100, end: 3761)]
    assert_equal(
      Table.new(
        name: "session",
        title: "Longest sessions",
        headers: %w[host requests started length],
        rows: [["h", "3", "2025-10-10 13:55", "1h 01m 01s"]]
      ),
      Logsum.session_table(sessions)
    )
  end
end

describe "build_table" do
  let(:full) do
    summary(
      total: 4,
      bytes: 100,
      statuses: [Count.new(key: "200", count: 4)],
      classes: [Count.new(key: "2xx", count: 4)],
      methods: [Count.new(key: "GET", count: 4)],
      paths: [Count.new(key: "/p", count: 4)],
      hosts: [Count.new(key: "h", count: 4)],
      agents: [Count.new(key: "Chrome", count: 4)],
      systems: [Count.new(key: "Linux", count: 4)],
      buckets: [Count.new(key: "b", count: 4)],
      weekdays: [Count.new(key: "Fri", count: 4)],
      kinds: [Count.new(key: "page", count: 4)],
      referers: [Count.new(key: "direct", count: 4)],
      bandwidth: [Count.new(key: "/p", count: 100)],
      peaks: [Count.new(key: "m", count: 4)],
      rates: [Rate.new(key: "r", total: 4, failures: 0)],
      sessions: [Session.new(host: "h", requests: 4, first: stamp, start: 0, end: 0)],
      timings: [Timing.new(key: "/p", requests: 4, mean: 1, max: 1)],
      latency: latency(count: 4),
      slowest: [entry],
      largest: [entry],
      errors: [LineError.new(line_number: 1, message: "m")]
    )
  end

  it "builds a table for every section, from the right data" do
    first_cell = ->(name) { Logsum.build_table(name, full, 5, 1).rows[0][0] }
    assert_equal "200 OK", first_cell.call("status")
    assert_equal "2xx", first_cell.call("class")
    assert_equal "GET", first_cell.call("method")
    assert_equal "/p", first_cell.call("path")
    assert_equal "h", first_cell.call("host")
    assert_equal "Chrome", first_cell.call("agent")
    assert_equal "Linux", first_cell.call("os")
    assert_equal "b", first_cell.call("hour")
    assert_equal "Fri", first_cell.call("weekday")
    assert_equal "page", first_cell.call("type")
    assert_equal "direct", first_cell.call("referer")
    assert_equal "/p", first_cell.call("bandwidth")
    assert_equal "m", first_cell.call("peak")
    assert_equal "r", first_cell.call("errorrate")
    assert_equal "h", first_cell.call("session")
    assert_equal "/p", first_cell.call("avgtime")
    assert_equal "min", first_cell.call("latency")
    assert_equal "1", first_cell.call("slow")
    assert_equal "1", first_cell.call("large")
    assert_equal "1", first_cell.call("errors")
  end

  it "names each table after its section and gives it a title" do
    Logsum::SECTIONS.each do |name|
      table = Logsum.build_table(name, full, 5, 1)
      assert_equal name, table.name
      assert_equal Logsum::TITLES[name], table.title
    end
  end

  it "builds tables in the order asked" do
    assert_equal %w[errors status], Logsum.build_tables(%w[errors status], full, 5, 1).map(&:name)
    assert_equal [], Logsum.build_tables([], full, 5, 1)
  end

  it "passes the limit and minimum on" do
    wide = summary(total: 3, paths: [Count.new(key: "a", count: 2), Count.new(key: "b", count: 1)])
    assert_equal 1, Logsum.build_tables(["path"], wide, 1, 1)[0].rows.length
    assert_equal 1, Logsum.build_tables(["path"], wide, 5, 2)[0].rows.length
  end
end
