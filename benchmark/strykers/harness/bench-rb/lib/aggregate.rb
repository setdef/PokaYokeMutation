# frozen_string_literal: true

require_relative "agent"
require_relative "format"
require_relative "paths"
require_relative "sessions"
require_relative "stats"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  def count_by(entries, key_of)
    counts = Hash.new(0)
    entries.each do |entry|
      counts[key_of.call(entry)] += 1
    end
    counts.map { |key, count| Count.new(key: key, count: count) }
  end

  def by_count_then_key(a, b)
    return b.count - a.count if a.count != b.count

    locale_compare(a.key, b.key)
  end

  def by_key(a, b)
    locale_compare(a.key, b.key)
  end

  def by_slowest(a, b)
    return b.seconds - a.seconds if a.seconds != b.seconds

    a.line_number - b.line_number
  end

  def by_largest(a, b)
    return b.bytes - a.bytes if a.bytes != b.bytes

    a.line_number - b.line_number
  end

  def top_entries(entries, compare, limit)
    stable_sort(entries, compare).first(limit)
  end

  def status_class(entry)
    "#{entry.status / 100}xx"
  end

  def failure?(entry)
    entry.status >= 500
  end

  def sum_by(entries, key_of)
    sums = Hash.new(0)
    entries.each do |entry|
      sums[key_of.call(entry)] += entry.bytes
    end
    sums.map { |key, count| Count.new(key: key, count: count) }
  end

  def rate_by(entries, key_of)
    rates = {}
    entries.each do |entry|
      key = key_of.call(entry)
      rate = (rates[key] ||= Rate.new(key: key, total: 0, failures: 0))
      rate.total += 1
      rate.failures += failure?(entry) ? 1 : 0
    end
    stable_sort(rates.values, ->(a, b) { locale_compare(a.key, b.key) })
  end

  def timing_by(entries, key_of)
    groups = {}
    entries.each do |entry|
      (groups[key_of.call(entry)] ||= []).push(entry.seconds)
    end
    timings = groups.map do |key, seconds|
      Timing.new(key: key, requests: seconds.length, mean: mean(seconds), max: seconds.max)
    end
    stable_sort(timings, lambda { |a, b|
      a.mean != b.mean ? b.mean - a.mean : locale_compare(a.key, b.key)
    })
  end

  def minute_label(entry)
    bucket_label(entry.timestamp, "minute")
  end

  def path_of(entry, normalize, depth)
    path = normalize ? normalize_path(entry.path) : entry.path
    limit_depth(path, depth)
  end

  def summarize(entries, errors, limit, bucket, normalize, depth)
    Summary.new(
      total: entries.length,
      bytes: sum(entries.map(&:bytes)),
      statuses: stable_sort(count_by(entries, ->(entry) { entry.status.to_s }), method(:by_key)),
      classes: stable_sort(count_by(entries, method(:status_class)), method(:by_key)),
      methods: stable_sort(count_by(entries, ->(entry) { entry.method }), method(:by_count_then_key)),
      paths: stable_sort(count_by(entries, ->(entry) { path_of(entry, normalize, depth) }), method(:by_count_then_key)),
      systems: stable_sort(count_by(entries, ->(entry) { os_family(entry.agent) }), method(:by_count_then_key)),
      hosts: stable_sort(count_by(entries, ->(entry) { entry.host }), method(:by_count_then_key)),
      agents: stable_sort(count_by(entries, ->(entry) { agent_family(entry.agent) }), method(:by_count_then_key)),
      buckets: stable_sort(count_by(entries, ->(entry) { bucket_label(entry.timestamp, bucket) }), method(:by_key)),
      weekdays: stable_sort(count_by(entries, ->(entry) { weekday_name(entry.timestamp) }), method(:by_count_then_key)),
      kinds: stable_sort(count_by(entries, ->(entry) { kind_of(entry.path) }), method(:by_count_then_key)),
      referers: stable_sort(count_by(entries, ->(entry) { referer_host(entry.referer) }), method(:by_count_then_key)),
      bandwidth: stable_sort(sum_by(entries, ->(entry) { path_of(entry, normalize, depth) }), method(:by_count_then_key)),
      peaks: stable_sort(count_by(entries, method(:minute_label)), method(:by_count_then_key)),
      rates: rate_by(entries, ->(entry) { bucket_label(entry.timestamp, bucket) }),
      timings: timing_by(entries, ->(entry) { path_of(entry, normalize, depth) }),
      sessions: stable_sort(find_sessions(entries), method(:longest_first)).first(limit),
      latency: latency_of(entries.map(&:seconds)),
      slowest: top_entries(entries, method(:by_slowest), limit),
      largest: top_entries(entries, method(:by_largest), limit),
      errors: errors
    )
  end
end
