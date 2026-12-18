# frozen_string_literal: true

require_relative "agent"
require_relative "errors"
require_relative "format"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  STATUS_PATTERN = /\A[1-5](\d{2}|xx)\z/

  def check_status_pattern(pattern)
    raise UsageError, "bad status \"#{pattern}\"; write 404 or 4xx" unless STATUS_PATTERN.match?(pattern)

    pattern
  end

  def parse_status_list(text)
    split_all(text, ",").map { |pattern| check_status_pattern(pattern) }
  end

  def parse_method_list(text)
    split_all(text, ",").map(&:upcase)
  end

  def parse_host_list(text)
    split_all(text, ",").map(&:downcase)
  end

  def parse_min_seconds(text)
    seconds = Float(text, exception: false)
    if text.strip == "" || seconds.nil? || !seconds.finite? || seconds < 0
      raise UsageError, "--slower-than must be a number of seconds, not \"#{text}\""
    end

    seconds
  end

  def matches_status?(status, patterns)
    return true if patterns.empty?

    text = status.to_s
    patterns.any? do |pattern|
      next text[0] == pattern[0] if pattern.end_with?("xx")

      text == pattern
    end
  end

  def matches_method?(method, methods)
    methods.empty? || methods.include?(method)
  end

  def matches_host?(host, hosts)
    hosts.empty? || hosts.include?(host)
  end

  def matches_speed?(seconds, min_seconds)
    seconds >= min_seconds
  end

  def matches_agent?(agent, no_bots)
    !no_bots || agent_family(agent) != "bot"
  end

  def matches_path?(path, prefix)
    path.start_with?(prefix)
  end

  def matches_range?(entry, filters)
    return false if !filters.since.nil? && compare_timestamps(entry.timestamp, filters.since) < 0
    return false if !filters.until.nil? && compare_timestamps(entry.timestamp, filters.until) >= 0

    true
  end

  def build_filters(options)
    Filters.new(
      methods: options.methods,
      statuses: options.statuses,
      hosts: options.hosts,
      path_prefix: options.path_prefix,
      min_seconds: options.min_seconds,
      no_bots: options.no_bots,
      since: options.since == "" ? nil : parse_boundary(options.since),
      until: options.until == "" ? nil : parse_boundary(options.until)
    )
  end

  def matches?(entry, filters)
    matches_method?(entry.method, filters.methods) &&
      matches_status?(entry.status, filters.statuses) &&
      matches_host?(entry.host, filters.hosts) &&
      matches_path?(entry.path, filters.path_prefix) &&
      matches_speed?(entry.seconds, filters.min_seconds) &&
      matches_agent?(entry.agent, filters.no_bots) &&
      matches_range?(entry, filters)
  end

  def apply_filters(entries, filters)
    entries.select { |entry| matches?(entry, filters) }
  end
end
