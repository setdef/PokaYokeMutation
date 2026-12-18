# analyze.rb RESULTS_DIR: one row per run, from each run's meta.json, report.json, stamped output, and memory samples.
require "json"
require "pathname"

DRY_RUN = { # the stamped span of each tool's run of every test with coverage: [start marker, end marker]
  "strykerjs" => [/Starting initial test run/, /Initial test run succeeded/],
  "strykernet" => [/Capture mutant coverage/, /mutants got status|total mutants will be tested|mutants will be tested/],
  "stryker4s" => [/Starting initial test run/, /Initial test run succeeded/],
  "pym" => [nil, /In the green rabbit test/]
}.freeze
REPORTED = { # each tool's own figure for its initial test run, in seconds
  "strykerjs" => ->(t) { (m = t.match(/net ([\d.]+) ms, overhead ([\d.]+) ms/)) && (Float(m[1]) + Float(m[2])) / 1000 },
  "stryker4s" => ->(t) { (m = t.match(/\(net ([^)]*)\)/)) && duration(m[1]) },
  "strykernet" => ->(_t) {},
  "pym" => ->(t) { (m = t.match(/(\d+) ms inside the poka-yokes and (\d+) ms outside/)) && (Integer(m[1]) + Integer(m[2])) / 1000.0 }
}.freeze
TEST_PROCESS = {
  "strykerjs" => /child-process-proxy-worker/,
  "strykernet" => /dotnet exec --runtimeconfig .*Logsum\.Tests\.runtimeconfig/,
  "stryker4s" => /\Ajava @/,
  "pym" => /ProjectProcess\.main/
}.freeze
STATUSES = %w[Killed Survived NoCoverage Timeout RuntimeError CompileError Ignored].freeze
UNITS = { "second" => 1, "millisecond" => 0.001, "minute" => 60 }.freeze
# A tool's output can hold any of these line breaks, and each ends a line of the stamped files.
LINE_END = /\r\n|[\n\r\v\f\x1c-\x1e\u0085\u2028\u2029]/

def duration(text)
  text.scan(/(\d+) (second|millisecond|minute)/).sum(0.0) { |amount, unit| Integer(amount) * UNITS.fetch(unit) }
end

def lines_of(path)
  lines = path.read(encoding: "UTF-8").scrub.split(LINE_END, -1)
  lines.pop if lines.last&.empty?
  lines
end

def stamped(run)
  %w[stdout.stamped stderr.stamped].map { |name| run / name }.select(&:exist?).flat_map do |path|
    lines_of(path).map do |line|
      time, _, text = line.partition("\t")
      [Float(time), text]
    end
  end.sort
end

def first(lines, pattern)
  lines.find { |_, text| text.match?(pattern) }&.first
end

def tsv(path)
  header, *rows = lines_of(path)
  keys = header.split("\t", -1)
  rows.map { |row| keys.zip(row.split("\t", -1)).to_h }
end

def median(numbers)
  sorted = numbers.sort
  middle = sorted.size / 2
  sorted.size.odd? ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2.0
end

def rounded(number, digits = nil)
  number&.round(*digits, half: :even)
end

def mib(kib)
  (kib / 1024.0).round(half: :even)
end

def statuses_of(run)
  report = (run / "report.json").exist? ? JSON.parse((run / "report.json").read) : { "files" => {} }
  report["files"].values.flat_map { |f| f["mutants"] }.map { |m| m["status"] }.tally.tap { |t| t.default = 0 }
end

def row(run)
  meta = JSON.parse((run / "meta.json").read)
  tool = meta["tool"]
  wall = meta["end"] - meta["start"]
  statuses = statuses_of(run)
  detected = statuses["Killed"] + statuses["Timeout"]
  undetected = statuses["Survived"] + statuses["NoCoverage"]
  lines = stamped(run)
  start, finish = DRY_RUN.fetch(tool)
  t1 = first(lines, finish)
  t0 = start && first(lines, start)
  text = lines.map { |_, l| l.gsub(/\e\[[0-9;]*m/, "") }.join("\n")
  reported = REPORTED.fetch(tool).call(text)
  span = t0 && t1 && t1 - t0
  dry = span || reported
  timeline = tsv(run / "timeline.tsv")
  tests = tsv(run / "processes.tsv").select { |p| p["command"].match?(TEST_PROCESS.fetch(tool)) }
  total = statuses.values.sum
  {
    "run" => run.basename.to_s, "tool" => tool, "size" => meta["size"], "config" => meta["config"], "rep" => meta["rep"], "exit" => meta["exit"],
    "wall_s" => rounded(wall, 1),
    "dry_run_span_s" => rounded(span, 2),
    "dry_run_reported_s" => rounded(reported, 3),
    "to_end_of_dry_run_s" => t1 && rounded(t1 - meta["start"], 1),
    "multiple" => dry && !dry.zero? ? rounded(wall / dry, 1) : nil,
    "mutants" => total, "ms_per_mutant" => total.positive? ? rounded(1000 * wall / total, 1) : nil,
    **STATUSES.to_h { |k| [k, statuses[k]] },
    "score" => (detected + undetected).positive? ? rounded(100.0 * detected / (detected + undetected), 2) : nil,
    "peak_pss_mib" => timeline.empty? ? nil : mib(timeline.map { |s| Integer(s["pss_kib"]) }.max),
    "peak_rss_mib" => timeline.empty? ? nil : mib(timeline.map { |s| Integer(s["rss_kib"]) }.max),
    "peak_processes" => timeline.empty? ? nil : timeline.map { |s| Integer(s["processes"]) }.max,
    "test_processes" => tests.size,
    "test_proc_peak_rss_mib_max" => tests.empty? ? nil : mib(tests.map { |p| Integer(p["peak_rss_kib"]) }.max),
    "test_proc_peak_rss_mib_median" => tests.empty? ? nil : mib(median(tests.map { |p| Integer(p["peak_rss_kib"]) })),
    "test_proc_peak_pss_mib_max" => tests.empty? ? nil : mib(tests.map { |p| Integer(p["peak_pss_kib"]) }.max)
  }
end

rows = Pathname(ARGV.fetch(0)).children.sort.select { |r| (r / "meta.json").exist? }.map { |r| row(r) }
$stdout.binmode
$stdout.write(([rows.first.keys] + rows.map(&:values)).map { |fields| "#{fields.join("\t")}\r\n" }.join)
