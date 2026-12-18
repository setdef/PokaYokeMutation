# frozen_string_literal: true

require_relative "errors"
require_relative "types"

module Logsum
  module_function

  MONTHS = %w[Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec].freeze

  MIN_YEAR = 1970

  BUCKETS = %w[minute hour day month].freeze

  LOG_PATTERN = %r{\A(\d{2})/([A-Za-z]{3})/(\d{4}):(\d{2}):(\d{2}):(\d{2}) ([+-]\d{4})\z}
  BOUNDARY_PATTERN = /\A(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2}))?)?\z/

  def month_number(name)
    index = MONTHS.index(name)
    raise LogParseError, "unknown month \"#{name}\"" if index.nil?

    index + 1
  end

  def leap_year?(year)
    return true if year % 400 == 0
    return false if year % 100 == 0

    year % 4 == 0
  end

  def days_in_month(year, month)
    return leap_year?(year) ? 29 : 28 if month == 2
    return 30 if month == 4 || month == 6 || month == 9 || month == 11

    31
  end

  def check_range(label, value, min, max)
    raise LogParseError, "#{label} #{value} is outside #{min} to #{max}" if value < min || value > max

    value
  end

  def check_day(year, month, day)
    check_range("day", day, 1, days_in_month(year, month))
  end

  def parse_timestamp(text)
    match = LOG_PATTERN.match(text)
    raise LogParseError, "bad timestamp \"#{text}\"" if match.nil?

    year = check_range("year", match[3].to_i, MIN_YEAR, 9999)
    month = month_number(match[2])
    Timestamp.new(
      year: year,
      month: month,
      day: check_day(year, month, match[1].to_i),
      hour: check_range("hour", match[4].to_i, 0, 23),
      minute: check_range("minute", match[5].to_i, 0, 59),
      second: check_range("second", match[6].to_i, 0, 59)
    )
  end

  def boundary_field(text, label, value, min, max)
    if value < min || value > max
      raise UsageError, "bad time \"#{text}\": #{label} #{value} is outside #{min} to #{max}"
    end

    value
  end

  def parse_boundary(text)
    match = BOUNDARY_PATTERN.match(text)
    if match.nil?
      raise UsageError, "bad time \"#{text}\"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]"
    end

    year = match[1].to_i
    month = boundary_field(text, "month", match[2].to_i, 1, 12)
    Timestamp.new(
      year: year,
      month: month,
      day: boundary_field(text, "day", match[3].to_i, 1, days_in_month(year, month)),
      hour: boundary_field(text, "hour", (match[4] || "0").to_i, 0, 23),
      minute: boundary_field(text, "minute", (match[5] || "0").to_i, 0, 59),
      second: boundary_field(text, "second", (match[6] || "0").to_i, 0, 59)
    )
  end

  def timestamp_key(timestamp)
    date = timestamp.year * 10000 + timestamp.month * 100 + timestamp.day
    time = timestamp.hour * 10000 + timestamp.minute * 100 + timestamp.second
    date * 1000000 + time
  end

  def days_before_year(year)
    days = 0
    (MIN_YEAR...year).each do |current|
      days += leap_year?(current) ? 366 : 365
    end
    days
  end

  def days_before_month(year, month)
    days = 0
    (1...month).each do |current|
      days += days_in_month(year, current)
    end
    days
  end

  def to_epoch_seconds(timestamp)
    days =
      days_before_year(timestamp.year) +
      days_before_month(timestamp.year, timestamp.month) +
      (timestamp.day - 1)
    days * 86400 + timestamp.hour * 3600 + timestamp.minute * 60 + timestamp.second
  end

  WEEKDAYS = %w[Thu Fri Sat Sun Mon Tue Wed].freeze

  def weekday_name(timestamp)
    days = to_epoch_seconds(timestamp) / 86400
    WEEKDAYS[days % 7]
  end

  def compare_timestamps(a, b)
    timestamp_key(a) - timestamp_key(b)
  end

  def pad(value, width)
    value.to_s.rjust(width, "0")
  end

  def bucket_label(timestamp, bucket)
    month = "#{pad(timestamp.year, 4)}-#{pad(timestamp.month, 2)}"
    day = "#{month}-#{pad(timestamp.day, 2)}"
    hour = "#{day} #{pad(timestamp.hour, 2)}:00"
    return month if bucket == "month"
    return day if bucket == "day"
    return hour if bucket == "hour"

    "#{day} #{pad(timestamp.hour, 2)}:#{pad(timestamp.minute, 2)}"
  end
end
