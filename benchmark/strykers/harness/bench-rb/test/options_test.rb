# frozen_string_literal: true

require "test_helper"

def assert_match_object(expected, actual)
  expected.each { |name, value| assert_equal value, actual[name] }
end

describe "need_value" do
  it "returns a value and rejects a missing one" do
    assert_equal "5", Logsum.need_value("--top", "5")
    raises_with(UsageError, "--top needs a value") { Logsum.need_value("--top", nil) }
  end
end

describe "parse_whole_number" do
  it "accepts a whole number at or above the least" do
    assert_equal 0, Logsum.parse_whole_number("--depth", "0", 0)
    assert_equal 7, Logsum.parse_whole_number("--depth", "7", 0)
    assert_equal 1, Logsum.parse_whole_number("--top", "1", 1)
  end

  ["", " ", "x", "1.5", "-1", "0", "Infinity"].each do |text|
    it "rejects #{text.inspect} when at least 1 is needed" do
      raises_with(UsageError, "--top must be a whole number of at least 1, not \"#{text}\"") do
        Logsum.parse_whole_number("--top", text, 1)
      end
    end
  end

  it "rejects a negative number when 0 is the least" do
    raises_including("at least 0") { Logsum.parse_whole_number("--depth", "-1", 0) }
  end
end

describe "parse_top" do
  it "reads a count of rows" do
    assert_equal 25, Logsum.parse_top("25")
    raises_including("--top must be") { Logsum.parse_top("0") }
  end
end

describe "parse_sections" do
  it "reads a list of known sections" do
    assert_equal %w[status slow], Logsum.parse_sections("status,slow")
  end

  it "rejects an unknown section" do
    raises_with(UsageError, "unknown section \"nope\"; choose from #{Logsum::SECTIONS.join(", ")}") do
      Logsum.parse_sections("status,nope")
    end
    assert_raises(UsageError) { Logsum.parse_sections("") }
  end

  it "knows every section" do
    assert_equal(
      %w[
        status class method path host agent hour latency slow large errors
        type referer bandwidth peak errorrate session os avgtime weekday
      ],
      Logsum::SECTIONS
    )
  end
end

describe "parse_choice" do
  it "accepts a choice and rejects another" do
    assert_equal "json", Logsum.parse_choice("--format", "json", Logsum::FORMATS)
    raises_with(UsageError, '--format must be one of text, json, csv, markdown, not "xml"') do
      Logsum.parse_choice("--format", "xml", Logsum::FORMATS)
    end
  end
end

describe "default_options" do
  it "prints everything, ten rows, as text, by the hour" do
    assert_equal(
      Options.new(
        file: "",
        sections: Logsum::SECTIONS,
        top: 10,
        help: false,
        format: "text",
        bucket: "hour",
        methods: [],
        statuses: [],
        hosts: [],
        path_prefix: "",
        min_seconds: 0,
        normalize: false,
        no_bots: false,
        depth: 0,
        min_count: 1,
        since: "",
        until: ""
      ),
      Logsum.default_options
    )
    assert_equal 10, Logsum::DEFAULT_TOP
  end
end

describe "apply_value_option" do
  apply = lambda do |name, value|
    options = Logsum.default_options
    Logsum.apply_value_option(options, name, value)
    options
  end

  [
    [["--top", "3"], { top: 3 }],
    [["-n", "3"], { top: 3 }],
    [["--sections", "path,host"], { sections: %w[path host] }],
    [["-s", "path"], { sections: ["path"] }],
    [["--format", "csv"], { format: "csv" }],
    [["-f", "json"], { format: "json" }],
    [["--bucket", "day"], { bucket: "day" }],
    [["-b", "minute"], { bucket: "minute" }],
    [["--method", "get,post"], { methods: %w[GET POST] }],
    [["--status", "404,5xx"], { statuses: %w[404 5xx] }],
    [["--host", "A.example"], { hosts: ["a.example"] }],
    [["--slower-than", "1.5"], { min_seconds: 1.5 }],
    [["--depth", "2"], { depth: 2 }],
    [["--min-count", "4"], { min_count: 4 }],
    [["--path-prefix", "/api"], { path_prefix: "/api" }],
    [["--since", "2025-01-01"], { since: "2025-01-01" }],
    [["--until", "2025-02-01"], { until: "2025-02-01" }]
  ].each do |(name, value), expected|
    it "applies #{[name, value].inspect}" do
      assert_match_object expected, apply.call(name, value)
    end
  end

  it "rejects an unknown name" do
    raises_with(UsageError, 'unknown option "--nope"') do
      Logsum.apply_value_option(Logsum.default_options, "--nope", "1")
    end
  end

  it "lists every option that takes a value" do
    Logsum::VALUE_OPTIONS.each do |name|
      Logsum.apply_value_option(Logsum.default_options, name, "1")
    rescue UsageError => error
      refute_match(/unknown option/, error.message)
    end
    assert_equal 17, Logsum::VALUE_OPTIONS.length
  end
end

describe "apply_argument" do
  it "sets a flag and uses one argument" do
    options = Logsum.default_options
    assert_equal 1, Logsum.apply_argument(options, ["--help"], 0)
    assert options.help
    assert_equal 1, Logsum.apply_argument(options, ["-h"], 0)
    assert_equal 1, Logsum.apply_argument(options, ["--no-bots"], 0)
    assert options.no_bots
    assert_equal 1, Logsum.apply_argument(options, ["--normalize"], 0)
    assert options.normalize
  end

  it "takes a value and uses two arguments" do
    options = Logsum.default_options
    assert_equal 2, Logsum.apply_argument(options, %w[x --top 4], 1)
    assert_equal 4, options.top
  end

  it "rejects an option with no value" do
    raises_with(UsageError, "--top needs a value") { Logsum.apply_argument(Logsum.default_options, ["--top"], 0) }
  end

  it "takes the file name" do
    options = Logsum.default_options
    assert_equal 1, Logsum.apply_argument(options, ["a.log"], 0)
    assert_equal "a.log", options.file
  end

  it "rejects a second file and an unknown option" do
    options = Logsum.default_options
    options.file = "a.log"
    raises_with(UsageError, "only one file may be given") { Logsum.apply_argument(options, ["b.log"], 0) }
    raises_with(UsageError, 'unknown option "-x"') { Logsum.apply_argument(Logsum.default_options, ["-x"], 0) }
  end
end

describe "parse_options" do
  it "reads a file name alone" do
    expected = Logsum.default_options
    expected.file = "a.log"
    assert_equal expected, Logsum.parse_options(["a.log"])
  end

  it "reads options before and after the file name" do
    options = Logsum.parse_options(%w[-n 3 a.log --format json --no-bots])
    assert_match_object({ file: "a.log", top: 3, format: "json", no_bots: true }, options)
  end

  it "lets the help flag stand alone" do
    assert Logsum.parse_options(["--help"]).help
  end

  it "rejects a missing file name" do
    raises_with(UsageError, "no file given") { Logsum.parse_options([]) }
    raises_with(UsageError, "no file given") { Logsum.parse_options(%w[-n 3]) }
  end

  it "passes on the error of an option" do
    assert_raises(UsageError) { Logsum.parse_options(%w[a.log --top x]) }
    raises_including('unknown option "--bogus"') { Logsum.parse_options(%w[a.log --bogus]) }
  end
end

describe "usage" do
  it "describes every option" do
    text = Logsum.usage
    assert text.start_with?("Usage: logsum [options] FILE\n\nOptions:\n")
    %w[
      --sections --top --format --bucket --method --status --host
      --slower-than --depth --min-count --no-bots --normalize --path-prefix
      --since --until --help
    ].each do |flag|
      assert_includes text, flag
    end
    assert_includes text, Logsum::SECTIONS.join(", ")
    assert_includes text, "(default: 10)"
  end
end
