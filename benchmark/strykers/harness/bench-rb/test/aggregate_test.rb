# frozen_string_literal: true

require "test_helper"

describe "count_by" do
  it "counts entries by key, in order of first appearance" do
    entries = [entry(path: "/b"), entry(path: "/a"), entry(path: "/b")]
    assert_equal(
      [Count.new(key: "/b", count: 2), Count.new(key: "/a", count: 1)],
      Logsum.count_by(entries, ->(e) { e.path })
    )
  end

  it "returns nothing for no entries" do
    assert_equal [], Logsum.count_by([], ->(e) { e.path })
  end
end

describe "sorting" do
  it "sorts counts by count, then key" do
    counts = [
      Count.new(key: "b", count: 1),
      Count.new(key: "a", count: 1),
      Count.new(key: "c", count: 3)
    ]
    assert_equal %w[c a b], counts.sort { |a, b| Logsum.by_count_then_key(a, b) }.map(&:key)
  end

  it "sorts counts by key" do
    assert_operator Logsum.by_key(Count.new(key: "a", count: 9), Count.new(key: "b", count: 1)), :<, 0
    assert_operator Logsum.by_key(Count.new(key: "b", count: 1), Count.new(key: "a", count: 9)), :>, 0
    assert_equal 0, Logsum.by_key(Count.new(key: "a", count: 1), Count.new(key: "a", count: 2))
  end

  it "sorts entries by seconds, slowest first, then by line" do
    a = entry(line_number: 1, seconds: 1)
    b = entry(line_number: 2, seconds: 2)
    c = entry(line_number: 3, seconds: 2)
    assert_equal [2, 3, 1], [a, c, b].sort { |x, y| Logsum.by_slowest(x, y) }.map(&:line_number)
  end

  it "sorts entries by bytes, largest first, then by line" do
    a = entry(line_number: 1, bytes: 1)
    b = entry(line_number: 2, bytes: 2)
    c = entry(line_number: 3, bytes: 2)
    assert_equal [2, 3, 1], [a, c, b].sort { |x, y| Logsum.by_largest(x, y) }.map(&:line_number)
  end
end

describe "top_entries" do
  it "returns a limited, sorted copy" do
    entries = [entry(line_number: 1, seconds: 1), entry(line_number: 2, seconds: 3), entry(line_number: 3, seconds: 2)]
    assert_equal [2, 3], Logsum.top_entries(entries, Logsum.method(:by_slowest), 2).map(&:line_number)
    assert_equal [1, 2, 3], entries.map(&:line_number)
  end
end

describe "small helpers" do
  it "names the status class" do
    assert_equal "4xx", Logsum.status_class(entry(status: 404))
    assert_equal "2xx", Logsum.status_class(entry(status: 200))
    assert_equal "5xx", Logsum.status_class(entry(status: 599))
  end

  it "calls 500 and above a failure" do
    assert Logsum.failure?(entry(status: 500))
    refute Logsum.failure?(entry(status: 499))
  end

  it "labels the minute" do
    assert_equal "2025-10-10 13:55", Logsum.minute_label(entry)
  end

  it "normalizes and limits a path on request" do
    e = entry(path: "/users/42/edit")
    assert_equal "/users/42/edit", Logsum.path_of(e, false, 0)
    assert_equal "/users/:id/edit", Logsum.path_of(e, true, 0)
    assert_equal "/users/*", Logsum.path_of(e, false, 1)
    assert_equal "/users/:id/*", Logsum.path_of(e, true, 2)
  end
end

describe "sum_by" do
  it "adds bytes by key" do
    entries = [entry(path: "/a", bytes: 5), entry(path: "/b", bytes: 1), entry(path: "/a", bytes: 7)]
    assert_equal(
      [Count.new(key: "/a", count: 12), Count.new(key: "/b", count: 1)],
      Logsum.sum_by(entries, ->(e) { e.path })
    )
  end
end

describe "rate_by" do
  it "counts requests and server errors by key, sorted by key" do
    entries = [
      entry(path: "/b", status: 500),
      entry(path: "/a", status: 200),
      entry(path: "/b", status: 404),
      entry(path: "/b", status: 503)
    ]
    assert_equal(
      [Rate.new(key: "/a", total: 1, failures: 0), Rate.new(key: "/b", total: 3, failures: 2)],
      Logsum.rate_by(entries, ->(e) { e.path })
    )
  end
end

describe "timing_by" do
  it "gives the mean and maximum, slowest mean first" do
    entries = [
      entry(path: "/a", seconds: 1),
      entry(path: "/b", seconds: 4),
      entry(path: "/a", seconds: 3),
      entry(path: "/c", seconds: 2)
    ]
    assert_equal(
      [
        Timing.new(key: "/b", requests: 1, mean: 4, max: 4),
        Timing.new(key: "/a", requests: 2, mean: 2, max: 3),
        Timing.new(key: "/c", requests: 1, mean: 2, max: 2)
      ],
      Logsum.timing_by(entries, ->(e) { e.path })
    )
  end
end

describe "summarize" do
  let(:entries) do
    [
      entry(line_number: 1, path: "/a", status: 200, bytes: 100, seconds: 0.5, method: "GET", host: "h1", agent: "Googlebot", referer: "https://x.example/p", timestamp: stamp(hour: 9)),
      entry(line_number: 2, path: "/a", status: 500, bytes: 300, seconds: 2, method: "POST", host: "h2", agent: "Mozilla/5.0 (Windows NT 10.0) Chrome/1", timestamp: stamp(hour: 10)),
      entry(line_number: 3, path: "/u/7/x", status: 404, bytes: 50, seconds: 1, method: "GET", host: "h1", timestamp: stamp(hour: 10))
    ]
  end
  let(:errors) { [LineError.new(line_number: 9, message: "bad")] }

  it "summarizes the entries" do
    result = Logsum.summarize(entries, errors, 2, "hour", false, 0)
    assert_equal 3, result.total
    assert_equal 450, result.bytes
    assert_equal(
      [Count.new(key: "200", count: 1), Count.new(key: "404", count: 1), Count.new(key: "500", count: 1)],
      result.statuses
    )
    assert_equal %w[2xx 4xx 5xx], result.classes.map(&:key)
    assert_equal [Count.new(key: "GET", count: 2), Count.new(key: "POST", count: 1)], result.methods
    assert_equal [Count.new(key: "/a", count: 2), Count.new(key: "/u/7/x", count: 1)], result.paths
    assert_equal [Count.new(key: "h1", count: 2), Count.new(key: "h2", count: 1)], result.hosts
    assert_equal(
      [Count.new(key: "bot", count: 1), Count.new(key: "Chrome", count: 1), Count.new(key: "none", count: 1)],
      result.agents
    )
    assert_equal [Count.new(key: "unknown", count: 2), Count.new(key: "Windows", count: 1)], result.systems
    assert_equal(
      [Count.new(key: "2025-10-10 09:00", count: 1), Count.new(key: "2025-10-10 10:00", count: 2)],
      result.buckets
    )
    assert_equal [Count.new(key: "Fri", count: 3)], result.weekdays
    assert_equal [Count.new(key: "other", count: 3)], result.kinds
    assert_equal [Count.new(key: "direct", count: 2), Count.new(key: "x.example", count: 1)], result.referers
    assert_equal [Count.new(key: "/a", count: 400), Count.new(key: "/u/7/x", count: 50)], result.bandwidth
    assert_equal [2, 1], result.peaks.map(&:count)
    assert_equal(
      [
        Rate.new(key: "2025-10-10 09:00", total: 1, failures: 0),
        Rate.new(key: "2025-10-10 10:00", total: 2, failures: 1)
      ],
      result.rates
    )
    assert_equal [["h1", 1], ["h1", 1]], result.sessions.map { |s| [s.host, s.requests] }
    assert_equal ["/a", "/u/7/x"], result.timings.map(&:key)
    assert_equal 3, result.latency.count
    assert_equal [2, 3], result.slowest.map(&:line_number)
    assert_equal [2, 1], result.largest.map(&:line_number)
    assert_same errors, result.errors
  end

  it "normalizes paths, limits their depth, and buckets by the given unit" do
    result = Logsum.summarize(entries, [], 5, "day", true, 2)
    assert_equal [Count.new(key: "/a", count: 2), Count.new(key: "/u/:id/*", count: 1)], result.paths
    assert_equal ["/a", "/u/:id/*"], result.bandwidth.map(&:key)
    assert_equal ["/a", "/u/:id/*"], result.timings.map(&:key)
    assert_equal [Count.new(key: "2025-10-10", count: 3)], result.buckets
    assert_equal ["2025-10-10"], result.rates.map(&:key)
  end

  it "summarizes nothing" do
    result = Logsum.summarize([], [], 5, "hour", false, 0)
    assert_equal 0, result.total
    assert_equal 0, result.bytes
    assert_equal 0, result.latency.count
    assert_equal [], result.slowest
  end
end
