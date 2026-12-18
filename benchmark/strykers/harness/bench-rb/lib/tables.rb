# frozen_string_literal: true

require_relative "format"
require_relative "status_text"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  TITLES = {
    "status" => "Requests by status",
    "class" => "Requests by status class",
    "method" => "Requests by method",
    "path" => "Requests by path",
    "host" => "Requests by host",
    "agent" => "Requests by user agent",
    "os" => "Requests by operating system",
    "weekday" => "Requests by day of the week",
    "avgtime" => "Slowest paths on average",
    "hour" => "Requests by time",
    "latency" => "Response time",
    "slow" => "Slowest requests",
    "large" => "Largest responses",
    "errors" => "Lines that did not parse",
    "type" => "Requests by kind of file",
    "referer" => "Requests by referer",
    "bandwidth" => "Bytes sent by path",
    "peak" => "Busiest minutes",
    "errorrate" => "Server errors by time",
    "session" => "Longest sessions"
  }.freeze

  def count_table(name, counts, total, limit, min_count)
    shown = counts.select { |item| item.count >= min_count }.first(limit)
    most = [0, *shown.map(&:count)].max
    rows = shown.map do |item|
      [
        item.key,
        item.count.to_s,
        format_percent(item.count, total),
        bar(item.count, most, 20)
      ]
    end
    Table.new(name: name, title: TITLES.fetch(name), headers: %w[key requests share chart], rows: rows)
  end

  def request_text(entry)
    "#{entry.method} #{entry.path}"
  end

  def slow_table(entries)
    rows = entries.map do |entry|
      [
        entry.line_number.to_s,
        format_seconds(entry.seconds),
        request_text(entry),
        entry.status.to_s
      ]
    end
    Table.new(name: "slow", title: TITLES.fetch("slow"), headers: %w[line time request status], rows: rows)
  end

  def large_table(entries)
    rows = entries.map do |entry|
      [
        entry.line_number.to_s,
        format_bytes(entry.bytes),
        request_text(entry),
        entry.status.to_s
      ]
    end
    Table.new(name: "large", title: TITLES.fetch("large"), headers: %w[line size request status], rows: rows)
  end

  def latency_table(latency)
    rows = [
      ["min", format_seconds(latency.min)],
      ["mean", format_seconds(latency.mean)],
      ["p50", format_seconds(latency.p50)],
      ["p90", format_seconds(latency.p90)],
      ["p99", format_seconds(latency.p99)],
      ["max", format_seconds(latency.max)]
    ]
    Table.new(name: "latency", title: TITLES.fetch("latency"), headers: %w[statistic time], rows: rows)
  end

  def error_table(errors, limit)
    rows = errors.first(limit).map { |error| [error.line_number.to_s, error.message] }
    Table.new(name: "errors", title: TITLES.fetch("errors"), headers: %w[line problem], rows: rows)
  end

  def bandwidth_table(counts, bytes, limit)
    rows = counts
      .first(limit)
      .map { |item| [item.key, format_bytes(item.count), format_percent(item.count, bytes)] }
    Table.new(name: "bandwidth", title: TITLES.fetch("bandwidth"), headers: %w[key bytes share], rows: rows)
  end

  def rate_table(rates, limit)
    rows = rates
      .first(limit)
      .map { |rate| [rate.key, rate.total.to_s, rate.failures.to_s, format_percent(rate.failures, rate.total)] }
    Table.new(name: "errorrate", title: TITLES.fetch("errorrate"), headers: %w[key requests failures rate], rows: rows)
  end

  def session_table(sessions)
    rows = sessions.map do |session|
      [
        session.host,
        session.requests.to_s,
        bucket_label(session.first, "minute"),
        format_duration(session.end - session.start)
      ]
    end
    Table.new(name: "session", title: TITLES.fetch("session"), headers: %w[host requests started length], rows: rows)
  end

  def status_table(counts, total, limit, min_count)
    table = count_table("status", counts, total, limit, min_count)
    table.rows.each do |row|
      row[0] = describe_status(row[0])
    end
    table
  end

  def timing_table(timings, limit)
    rows = timings
      .first(limit)
      .map { |timing| [timing.key, timing.requests.to_s, format_seconds(timing.mean), format_seconds(timing.max)] }
    Table.new(name: "avgtime", title: TITLES.fetch("avgtime"), headers: %w[key requests mean max], rows: rows)
  end

  def build_table(name, summary, limit, min_count)
    case name
    when "status"
      status_table(summary.statuses, summary.total, limit, min_count)
    when "class"
      count_table(name, summary.classes, summary.total, limit, min_count)
    when "method"
      count_table(name, summary.methods, summary.total, limit, min_count)
    when "path"
      count_table(name, summary.paths, summary.total, limit, min_count)
    when "host"
      count_table(name, summary.hosts, summary.total, limit, min_count)
    when "agent"
      count_table(name, summary.agents, summary.total, limit, min_count)
    when "hour"
      count_table(name, summary.buckets, summary.total, limit, min_count)
    when "os"
      count_table(name, summary.systems, summary.total, limit, min_count)
    when "weekday"
      count_table(name, summary.weekdays, summary.total, limit, min_count)
    when "avgtime"
      timing_table(summary.timings, limit)
    when "latency"
      latency_table(summary.latency)
    when "slow"
      slow_table(summary.slowest)
    when "large"
      large_table(summary.largest)
    when "type"
      count_table(name, summary.kinds, summary.total, limit, min_count)
    when "referer"
      count_table(name, summary.referers, summary.total, limit, min_count)
    when "bandwidth"
      bandwidth_table(summary.bandwidth, summary.bytes, limit)
    when "peak"
      count_table(name, summary.peaks, summary.total, limit, min_count)
    when "session"
      session_table(summary.sessions)
    when "errorrate"
      rate_table(summary.rates, limit)
    else
      error_table(summary.errors, limit)
    end
  end

  def build_tables(sections, summary, limit, min_count)
    sections.map { |name| build_table(name, summary, limit, min_count) }
  end
end
