# frozen_string_literal: true

require "test_helper"

def session(**overrides)
  Session.new(**{ host: "h", requests: 1, first: stamp, start: 0, end: 0 }, **overrides)
end

describe "by_host_then_time" do
  it "sorts by host, then time, then line" do
    a = entry(host: "a", line_number: 5)
    b = entry(host: "b", line_number: 1)
    early = entry(host: "a", line_number: 9, timestamp: stamp(second: 0))
    same_time = entry(host: "a", line_number: 6)
    sorted = [b, a, early, same_time].sort { |x, y| Logsum.by_host_then_time(x, y) }
    assert_equal [9, 5, 6, 1], sorted.map(&:line_number)
  end
end

describe "starts_new_session?" do
  let(:previous) { entry(host: "a") }

  it "starts one when there is no previous entry" do
    assert Logsum.starts_new_session?(nil, previous)
  end

  it "starts one for another host" do
    assert Logsum.starts_new_session?(previous, entry(host: "b"))
  end

  it "continues within the gap, ends included, and starts one past it" do
    assert_equal 1800, Logsum::SESSION_GAP_SECONDS
    later = ->(minute, second) { entry(host: "a", timestamp: stamp(hour: 14, minute: minute, second: second)) }
    refute Logsum.starts_new_session?(previous, later.call(25, 36))
    assert Logsum.starts_new_session?(previous, later.call(25, 37))
    refute Logsum.starts_new_session?(previous, entry(host: "a"))
  end
end

describe "open_session and extend_session" do
  it "opens a session at an entry and extends it" do
    opened = Logsum.open_session(entry(host: "a"))
    assert_equal Session.new(host: "a", requests: 1, first: stamp, start: 1760104536, end: 1760104536), opened
    Logsum.extend_session(opened, entry(timestamp: stamp(second: 46)))
    assert_equal 2, opened.requests
    assert_equal 1760104546, opened.end
  end
end

describe "find_sessions" do
  it "groups each host's requests into sessions" do
    entries = [
      entry(host: "b", line_number: 1),
      entry(host: "a", line_number: 2, timestamp: stamp(hour: 10, minute: 0)),
      entry(host: "a", line_number: 3, timestamp: stamp(hour: 10, minute: 4)),
      entry(host: "a", line_number: 4, timestamp: stamp(hour: 14))
    ]
    sessions = Logsum.find_sessions(entries)
    assert_equal [["a", 2, 240], ["a", 1, 0], ["b", 1, 0]], sessions.map { |s| [s.host, s.requests, s.end - s.start] }
  end

  it "finds none in no entries" do
    assert_equal [], Logsum.find_sessions([])
  end
end

describe "longest_first" do
  it "sorts by length, then requests, then host" do
    sessions = [
      session(host: "d", requests: 1, end: 10),
      session(host: "c", requests: 5, end: 5),
      session(host: "b", requests: 2, end: 5),
      session(host: "a", requests: 2, end: 5)
    ]
    assert_equal %w[d c a b], sessions.sort { |x, y| Logsum.longest_first(x, y) }.map(&:host)
  end
end
