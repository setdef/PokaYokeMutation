# frozen_string_literal: true

require_relative "format"
require_relative "stats"
require_relative "timestamp"
require_relative "types"

module Logsum
  module_function

  SESSION_GAP_SECONDS = 1800

  def by_host_then_time(a, b)
    return locale_compare(a.host, b.host) if a.host != b.host

    gap = to_epoch_seconds(a.timestamp) - to_epoch_seconds(b.timestamp)
    gap != 0 ? gap : a.line_number - b.line_number
  end

  def starts_new_session?(previous, entry)
    return true if previous.nil? || previous.host != entry.host

    gap = to_epoch_seconds(entry.timestamp) - to_epoch_seconds(previous.timestamp)
    gap > SESSION_GAP_SECONDS
  end

  def open_session(entry)
    start = to_epoch_seconds(entry.timestamp)
    Session.new(host: entry.host, requests: 1, first: entry.timestamp, start: start, end: start)
  end

  def extend_session(session, entry)
    session.requests += 1
    session.end = to_epoch_seconds(entry.timestamp)
  end

  def find_sessions(entries)
    sessions = []
    previous = nil
    stable_sort(entries, method(:by_host_then_time)).each do |entry|
      if starts_new_session?(previous, entry)
        sessions.push(open_session(entry))
      else
        extend_session(sessions.last, entry)
      end
      previous = entry
    end
    sessions
  end

  def longest_first(a, b)
    length_a = a.end - a.start
    length_b = b.end - b.start
    return length_b - length_a if length_a != length_b
    return b.requests - a.requests if a.requests != b.requests

    locale_compare(a.host, b.host)
  end
end
