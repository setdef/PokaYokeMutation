# frozen_string_literal: true

require "test_helper"
require "json"

Fake = Struct.new(:streams, :out, :err, :read)

def fake(files)
  out = []
  err = []
  read = []
  streams = Logsum::Streams.new(
    read_file: lambda { |path|
      read.push(path)
      text = files[path]
      raise Errno::ENOENT, path if text.nil?

      text
    },
    out: ->(text) { out.push(text) },
    err: ->(text) { err.push(text) }
  )
  Fake.new(streams, out, err, read)
end

LOG = [
  Support.log_line(request: "GET /a HTTP/1.1", status: "200", seconds: "0.5"),
  Support.log_line(request: "GET /b HTTP/1.1", status: "500", seconds: "2"),
  Support.log_line(request: "POST /a HTTP/1.1", status: "404", seconds: "1")
].join("\n") + "\n"

describe "split_lines" do
  it "splits on newlines and drops the last empty piece" do
    assert_equal %w[a b], Logsum.split_lines("a\nb\n")
    assert_equal %w[a b], Logsum.split_lines("a\nb")
    assert_equal [], Logsum.split_lines("")
  end

  it "keeps blank lines in the middle and strips carriage returns" do
    assert_equal ["a", "", "b"], Logsum.split_lines("a\r\n\r\nb\r\n")
    assert_equal ["a\rb"], Logsum.split_lines("a\rb")
  end
end

describe "file_error?" do
  it "is true for an error with a code" do
    assert Logsum.file_error?(Errno::EACCES.new("x"))
    refute Logsum.file_error?(StandardError.new("x"))
    refute Logsum.file_error?("x")
    refute Logsum.file_error?(Struct.new(:code).new("x"))
  end
end

describe "summary_of" do
  it "parses, filters, and summarizes" do
    result = Logsum.summary_of(LOG, options(statuses: %w[5xx 4xx], top: 1))
    assert_equal 2, result.total
    assert_equal 1, result.slowest.length
  end

  it "keeps the lines that did not parse" do
    result = Logsum.summary_of(LOG + "garbage\n", options)
    assert_equal [LineError.new(line_number: 4, message: "line does not match the access-log format")], result.errors
  end

  it "buckets, normalizes, and limits depth as asked" do
    result = Logsum.summary_of(LOG, options(bucket: "month", normalize: true, depth: 1))
    assert_equal [Count.new(key: "2025-10", count: 3)], result.buckets
    assert_equal [Count.new(key: "/a", count: 2), Count.new(key: "/b", count: 1)], result.paths
  end
end

describe "run" do
  it "prints help and exits 0 without reading a file" do
    f = fake({})
    assert_equal 0, Logsum.run(["--help"], f.streams)
    assert_equal [Logsum.usage + "\n"], f.out
    assert_equal [], f.read
    assert_equal [], f.err
  end

  it "prints a text report and exits 0" do
    f = fake({ "a.log" => LOG })
    assert_equal 0, Logsum.run(%w[--sections status,slow --top 2 a.log], f.streams)
    assert_equal ["a.log"], f.read
    assert_equal [], f.err
    assert_equal 1, f.out.length
    assert_equal(
      [
        "Requests: 3",
        "Bytes sent: 6.8 KiB",
        "Unparsed lines: 0",
        "",
        "Requests by status",
        "------------------",
        "key            requests  share                 chart",
        "200 OK                1  33.3%  ####################",
        "404 Not Found         1  33.3%  ####################",
        "",
        "Slowest requests",
        "----------------",
        "line    time  request  status",
        "2     2.00 s   GET /b     500",
        "3     1.00 s  POST /a     404",
        ""
      ].join("\n"),
      f.out[0]
    )
  end

  it "prints json and csv and markdown" do
    json = fake({ "a.log" => LOG })
    assert_equal 0, Logsum.run(%w[-f json -s method a.log], json.streams)
    assert_equal(
      [
        { "key" => "GET", "requests" => "2", "share" => "66.7%", "chart" => "####################" },
        { "key" => "POST", "requests" => "1", "share" => "33.3%", "chart" => "##########" }
      ],
      JSON.parse(json.out[0])["sections"]["method"]
    )
    csv = fake({ "a.log" => LOG })
    assert_equal 0, Logsum.run(%w[-f csv -s class a.log], csv.streams)
    assert_includes csv.out[0], "class,2xx,1,33.3%"
    markdown = fake({ "a.log" => LOG })
    assert_equal 0, Logsum.run(%w[-f markdown -s class a.log], markdown.streams)
    assert_includes markdown.out[0], "## Requests by status class"
  end

  it "exits 1 when some lines did not parse, and still prints the report" do
    f = fake({ "a.log" => LOG + "garbage\n" })
    assert_equal 1, Logsum.run(%w[-s errors a.log], f.streams)
    assert_includes f.out[0], "Unparsed lines: 1"
    assert_match(/4 +line does not match the access-log format/, f.out[0])
    assert_equal [], f.err
  end

  it "exits 2 with the usage on a usage error" do
    f = fake({})
    assert_equal 2, Logsum.run(["--top"], f.streams)
    assert_equal [], f.out
    assert_equal ["logsum: --top needs a value\n#{Logsum.usage}\n"], f.err
  end

  it "exits 2 on a bad time" do
    f = fake({ "a.log" => LOG })
    assert_equal 2, Logsum.run(%w[--since soon a.log], f.streams)
    assert_includes f.err[0], 'bad time "soon"'
  end

  it "exits 2 when the file cannot be read" do
    f = fake({})
    assert_equal 2, Logsum.run(["missing.log"], f.streams)
    assert_equal ["logsum: cannot read file: No such file or directory - missing.log\n"], f.err
  end

  it "passes on any other error" do
    streams = fake({}).streams
    streams.read_file = ->(_path) { raise TypeError, "boom" }
    raises_including("boom") { Logsum.run(["a.log"], streams) }
  end
end

describe "real_streams" do
  it "reads files and writes to the process streams" do
    streams = Logsum.real_streams
    out, err = capture_io do
      streams.out.call("to out")
      streams.err.call("to err")
    end
    assert_equal "to out", out
    assert_equal "to err", err
    assert_includes streams.read_file.call(File.join(__dir__, "support.rb")), "def log_line"
    assert_raises(Errno::ENOENT) { streams.read_file.call("/no/such/file") }
  end
end
