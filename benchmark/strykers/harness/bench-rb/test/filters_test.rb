# frozen_string_literal: true

require "test_helper"

def filters(**overrides)
  Filters.new(
    **{ methods: [], statuses: [], hosts: [], path_prefix: "", min_seconds: 0, no_bots: false, since: nil, until: nil },
    **overrides
  )
end

describe "check_status_pattern" do
  it "accepts a code or a class" do
    assert_equal "404", Logsum.check_status_pattern("404")
    assert_equal "5xx", Logsum.check_status_pattern("5xx")
    assert_equal "100", Logsum.check_status_pattern("100")
    assert_equal "599", Logsum.check_status_pattern("599")
  end

  ["", "6xx", "0xx", "600", "99", "4x", "40x", "xx", "4XX", "4044", "a404", " 404"].each do |text|
    it "rejects #{text.inspect}" do
      raises_with(UsageError, "bad status \"#{text}\"; write 404 or 4xx") { Logsum.check_status_pattern(text) }
    end
  end
end

describe "list parsers" do
  it "splits statuses" do
    assert_equal %w[404 5xx], Logsum.parse_status_list("404,5xx")
    assert_raises(UsageError) { Logsum.parse_status_list("404,abc") }
  end

  it "upcases methods" do
    assert_equal %w[GET POST], Logsum.parse_method_list("get,Post")
  end

  it "lowercases hosts" do
    assert_equal %w[a.example 10.0.0.1], Logsum.parse_host_list("A.example,10.0.0.1")
  end
end

describe "parse_min_seconds" do
  it "reads a non-negative number" do
    assert_equal 0, Logsum.parse_min_seconds("0")
    assert_equal 1.5, Logsum.parse_min_seconds("1.5")
  end

  ["", "  ", "-1", "x", "Infinity", "NaN"].each do |text|
    it "rejects #{text.inspect}" do
      raises_with(UsageError, "--slower-than must be a number of seconds, not \"#{text}\"") do
        Logsum.parse_min_seconds(text)
      end
    end
  end
end

describe "matches_status?" do
  it "matches everything when there are no patterns" do
    assert Logsum.matches_status?(404, [])
  end

  it "matches a code exactly" do
    assert Logsum.matches_status?(404, ["404"])
    refute Logsum.matches_status?(405, ["404"])
    assert Logsum.matches_status?(404, %w[200 404])
  end

  it "matches a class by its first digit" do
    assert Logsum.matches_status?(503, ["5xx"])
    refute Logsum.matches_status?(403, ["5xx"])
    assert Logsum.matches_status?(200, %w[5xx 2xx])
  end
end

describe "matches_method?, matches_host?, matches_path?, matches_speed?, matches_agent?" do
  it "matches a method" do
    assert Logsum.matches_method?("GET", [])
    assert Logsum.matches_method?("GET", ["GET"])
    refute Logsum.matches_method?("GET", ["POST"])
  end

  it "matches a host" do
    assert Logsum.matches_host?("a", [])
    assert Logsum.matches_host?("a", %w[a b])
    refute Logsum.matches_host?("c", %w[a b])
  end

  it "matches a path prefix" do
    assert Logsum.matches_path?("/api/x", "")
    assert Logsum.matches_path?("/api/x", "/api")
    refute Logsum.matches_path?("/x/api", "/api")
  end

  it "matches a speed, ends included" do
    assert Logsum.matches_speed?(1, 1)
    refute Logsum.matches_speed?(0.9, 1)
    assert Logsum.matches_speed?(2, 1)
  end

  it "drops bots only when asked" do
    assert Logsum.matches_agent?("Googlebot", false)
    refute Logsum.matches_agent?("Googlebot", true)
    assert Logsum.matches_agent?("Chrome/1", true)
  end
end

describe "matches_range?" do
  let(:e) { entry }

  it "matches with no bounds" do
    assert Logsum.matches_range?(e, filters)
  end

  it "includes the since bound and excludes the until bound" do
    assert Logsum.matches_range?(e, filters(since: stamp))
    refute Logsum.matches_range?(e, filters(since: stamp(second: 37)))
    refute Logsum.matches_range?(e, filters(until: stamp))
    assert Logsum.matches_range?(e, filters(until: stamp(second: 37)))
  end

  it "checks both bounds together" do
    assert Logsum.matches_range?(e, filters(since: stamp(hour: 13), until: stamp(hour: 14)))
    refute Logsum.matches_range?(e, filters(since: stamp(hour: 10), until: stamp(hour: 11)))
  end
end

describe "build_filters" do
  it "copies the options and leaves empty times as nil" do
    built = Logsum.build_filters(
      options(methods: ["GET"], statuses: ["5xx"], hosts: ["h"], path_prefix: "/a", min_seconds: 2, no_bots: true)
    )
    assert_equal(
      Filters.new(
        methods: ["GET"],
        statuses: ["5xx"],
        hosts: ["h"],
        path_prefix: "/a",
        min_seconds: 2,
        no_bots: true,
        since: nil,
        until: nil
      ),
      built
    )
  end

  it "parses the times" do
    built = Logsum.build_filters(options(since: "2025-10-10", until: "2025-10-11T01:02:03"))
    assert_equal stamp(hour: 0, minute: 0, second: 0), built.since
    assert_equal stamp(day: 11, hour: 1, minute: 2, second: 3), built.until
  end

  it "rejects a bad time" do
    assert_raises(UsageError) { Logsum.build_filters(options(since: "soon")) }
    assert_raises(UsageError) { Logsum.build_filters(options(until: "soon")) }
  end
end

describe "matches? and apply_filters" do
  it "requires every filter to match" do
    e = entry(method: "GET", status: 500, host: "h", path: "/api/x", seconds: 2, agent: "Chrome/1")
    all = filters(
      methods: ["GET"], statuses: ["5xx"], hosts: ["h"], path_prefix: "/api", min_seconds: 1, no_bots: true,
      since: stamp(hour: 0)
    )
    assert Logsum.matches?(e, all)
    refute Logsum.matches?(e, all.with(methods: ["POST"]))
    refute Logsum.matches?(e, all.with(statuses: ["4xx"]))
    refute Logsum.matches?(e, all.with(hosts: ["x"]))
    refute Logsum.matches?(e, all.with(path_prefix: "/x"))
    refute Logsum.matches?(e, all.with(min_seconds: 3))
    refute Logsum.matches?(e.with(agent: "bot"), all)
    refute Logsum.matches?(e, all.with(since: stamp(hour: 14)))
  end

  it "keeps the matching entries in order" do
    entries = [entry(line_number: 1, status: 200), entry(line_number: 2, status: 500), entry(line_number: 3, status: 502)]
    assert_equal [2, 3], Logsum.apply_filters(entries, filters(statuses: ["5xx"])).map(&:line_number)
  end
end
