# frozen_string_literal: true

require "test_helper"

describe "month_number" do
  it "numbers January as 1 and December as 12" do
    assert_equal 1, Logsum.month_number("Jan")
    assert_equal 10, Logsum.month_number("Oct")
    assert_equal 12, Logsum.month_number("Dec")
  end

  it "rejects an unknown month" do
    raises_with(LogParseError, 'unknown month "Foo"') { Logsum.month_number("Foo") }
  end

  it "is case sensitive" do
    assert_raises(LogParseError) { Logsum.month_number("oct") }
  end
end

describe "leap_year?" do
  [
    [2024, true],
    [2025, false],
    [1900, false],
    [2000, true],
    [2100, false],
    [2400, true]
  ].each do |year, expected|
    it "year #{year} is leap: #{expected}" do
      assert_equal expected, Logsum.leap_year?(year)
    end
  end
end

describe "days_in_month" do
  [
    [2025, 1, 31],
    [2025, 2, 28],
    [2024, 2, 29],
    [2025, 3, 31],
    [2025, 4, 30],
    [2025, 5, 31],
    [2025, 6, 30],
    [2025, 7, 31],
    [2025, 8, 31],
    [2025, 9, 30],
    [2025, 10, 31],
    [2025, 11, 30],
    [2025, 12, 31]
  ].each do |year, month, days|
    it "#{year} month #{month} has #{days} days" do
      assert_equal days, Logsum.days_in_month(year, month)
    end
  end
end

describe "check_range" do
  it "returns a value inside the range, ends included" do
    assert_equal 0, Logsum.check_range("hour", 0, 0, 23)
    assert_equal 23, Logsum.check_range("hour", 23, 0, 23)
    assert_equal 5, Logsum.check_range("hour", 5, 0, 23)
  end

  it "rejects a value below the range" do
    raises_with(LogParseError, "day 0 is outside 1 to 31") { Logsum.check_range("day", 0, 1, 31) }
  end

  it "rejects a value above the range" do
    raises_with(LogParseError, "hour 24 is outside 0 to 23") { Logsum.check_range("hour", 24, 0, 23) }
  end
end

describe "check_day" do
  it "accepts the last day of a month" do
    assert_equal 29, Logsum.check_day(2024, 2, 29)
    assert_equal 30, Logsum.check_day(2025, 4, 30)
  end

  it "rejects a day past the end of the month" do
    raises_including("day 29 is outside 1 to 28") { Logsum.check_day(2025, 2, 29) }
    raises_including("day 31 is outside 1 to 30") { Logsum.check_day(2025, 4, 31) }
  end
end

describe "parse_timestamp" do
  it "parses a log timestamp" do
    assert_equal stamp, Logsum.parse_timestamp("10/Oct/2025:13:55:36 +0000")
  end

  it "ignores the zone offset" do
    assert_equal(
      stamp(year: 1970, month: 1, day: 1, hour: 0, minute: 0, second: 0),
      Logsum.parse_timestamp("01/Jan/1970:00:00:00 -0700")
    )
  end

  ["", "10/Oct/2025 13:55:36 +0000", "10/Oct/2025:13:55:36", "1/Oct/2025:13:55:36 +0000", "10/Oct/2025:13:55:36 0000"].each do |text|
    it "rejects the malformed text #{text.inspect}" do
      raises_with(LogParseError, "bad timestamp \"#{text}\"") { Logsum.parse_timestamp(text) }
    end
  end

  it "rejects an unknown month" do
    raises_including('unknown month "Foo"') { Logsum.parse_timestamp("10/Foo/2025:13:55:36 +0000") }
  end

  it "rejects a year before 1970" do
    raises_including("year 1969 is outside 1970 to 9999") { Logsum.parse_timestamp("10/Oct/1969:13:55:36 +0000") }
  end

  it "rejects a day, hour, minute, or second out of range" do
    raises_including("day 31 is outside 1 to 30") { Logsum.parse_timestamp("31/Apr/2025:13:55:36 +0000") }
    raises_including("day 0 is outside 1 to 30") { Logsum.parse_timestamp("00/Apr/2025:13:55:36 +0000") }
    raises_including("hour 24 is outside 0 to 23") { Logsum.parse_timestamp("10/Oct/2025:24:55:36 +0000") }
    raises_including("minute 60 is outside 0 to 59") { Logsum.parse_timestamp("10/Oct/2025:13:60:36 +0000") }
    raises_including("second 60 is outside 0 to 59") { Logsum.parse_timestamp("10/Oct/2025:13:55:60 +0000") }
  end

  it "accepts the last valid values" do
    assert_equal(
      stamp(year: 2024, month: 2, day: 29, hour: 23, minute: 59, second: 59),
      Logsum.parse_timestamp("29/Feb/2024:23:59:59 +0000")
    )
  end
end

describe "parse_boundary" do
  it "parses a date alone as midnight" do
    assert_equal stamp(hour: 0, minute: 0, second: 0), Logsum.parse_boundary("2025-10-10")
  end

  it "parses a date and a time" do
    assert_equal stamp(second: 0), Logsum.parse_boundary("2025-10-10T13:55")
  end

  it "parses a date, a time, and seconds" do
    assert_equal stamp, Logsum.parse_boundary("2025-10-10T13:55:36")
  end

  it "rejects text that is not a time" do
    raises_with(UsageError, 'bad time "yesterday"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]') do
      Logsum.parse_boundary("yesterday")
    end
  end

  it "rejects a value out of range as a usage error" do
    raises_with(UsageError, 'bad time "2025-13-01": month 13 is outside 1 to 12') { Logsum.parse_boundary("2025-13-01") }
    raises_with(UsageError, 'bad time "2025-00-01": month 0 is outside 1 to 12') { Logsum.parse_boundary("2025-00-01") }
    raises_including('bad time "2025-02-30": day 30 is outside 1 to 28') { Logsum.parse_boundary("2025-02-30") }
    raises_including('bad time "2025-10-10T24:00": hour 24 is outside 0 to 23') { Logsum.parse_boundary("2025-10-10T24:00") }
    raises_including("minute 60 is outside 0 to 59") { Logsum.parse_boundary("2025-10-10T23:60") }
    raises_including("second 60 is outside 0 to 59") { Logsum.parse_boundary("2025-10-10T23:59:60") }
  end

  it "accepts the last valid values" do
    assert_equal(
      stamp(month: 12, day: 31, hour: 23, minute: 59, second: 59),
      Logsum.parse_boundary("2025-12-31T23:59:59")
    )
    assert_equal stamp(month: 1, day: 1, hour: 0, minute: 0, second: 0), Logsum.parse_boundary("2025-01-01")
  end
end

describe "timestamp_key and compare_timestamps" do
  it "builds a key that sorts like time" do
    assert_equal 20251010135536, Logsum.timestamp_key(stamp)
    assert_equal 20250102030405, Logsum.timestamp_key(stamp(month: 1, day: 2, hour: 3, minute: 4, second: 5))
  end

  it "compares by every field, most significant first" do
    assert_equal 0, Logsum.compare_timestamps(stamp, stamp)
    assert_operator Logsum.compare_timestamps(stamp(second: 37), stamp), :>, 0
    assert_operator Logsum.compare_timestamps(stamp(minute: 54), stamp), :<, 0
    assert_operator Logsum.compare_timestamps(stamp(hour: 14), stamp(minute: 0)), :>, 0
    assert_operator Logsum.compare_timestamps(stamp(day: 9), stamp(hour: 23)), :<, 0
    assert_operator Logsum.compare_timestamps(stamp(month: 11), stamp(day: 31)), :>, 0
    assert_operator Logsum.compare_timestamps(stamp(year: 2024), stamp(month: 12)), :<, 0
  end
end

describe "epoch arithmetic" do
  it "counts the days before a year from 1970" do
    assert_equal 0, Logsum.days_before_year(1970)
    assert_equal 365, Logsum.days_before_year(1971)
    assert_equal 365 + 365 + 366, Logsum.days_before_year(1973)
  end

  it "counts the days before a month" do
    assert_equal 0, Logsum.days_before_month(2025, 1)
    assert_equal 59, Logsum.days_before_month(2025, 3)
    assert_equal 60, Logsum.days_before_month(2024, 3)
  end

  it "converts a timestamp to epoch seconds" do
    assert_equal 0, Logsum.to_epoch_seconds(stamp(year: 1970, month: 1, day: 1, hour: 0, minute: 0, second: 0))
    assert_equal 90061, Logsum.to_epoch_seconds(stamp(year: 1970, month: 1, day: 2, hour: 1, minute: 1, second: 1))
    assert_equal 1760104536, Logsum.to_epoch_seconds(stamp)
  end

  it "names the weekday" do
    assert_equal "Thu", Logsum.weekday_name(stamp(year: 1970, month: 1, day: 1))
    assert_equal "Fri", Logsum.weekday_name(stamp)
    assert_equal "Sat", Logsum.weekday_name(stamp(day: 11))
    assert_equal "Sun", Logsum.weekday_name(stamp(day: 12))
    assert_equal "Mon", Logsum.weekday_name(stamp(day: 13))
    assert_equal "Tue", Logsum.weekday_name(stamp(day: 14))
    assert_equal "Wed", Logsum.weekday_name(stamp(day: 15))
    assert_equal "Thu", Logsum.weekday_name(stamp(day: 16))
  end
end

describe "pad" do
  it "pads with zeros to a width" do
    assert_equal "05", Logsum.pad(5, 2)
    assert_equal "2025", Logsum.pad(2025, 4)
    assert_equal "0007", Logsum.pad(7, 4)
  end
end

describe "bucket_label" do
  it "labels by minute" do
    assert_equal "2025-10-10 03:04", Logsum.bucket_label(stamp(hour: 3, minute: 4), "minute")
  end

  it "labels by hour" do
    assert_equal "2025-10-10 03:00", Logsum.bucket_label(stamp(hour: 3), "hour")
  end

  it "labels by day" do
    assert_equal "2025-02-03", Logsum.bucket_label(stamp(month: 2, day: 3), "day")
  end

  it "labels by month" do
    assert_equal "2025-02", Logsum.bucket_label(stamp(month: 2), "month")
  end

  it "lists the buckets" do
    assert_equal %w[minute hour day month], Logsum::BUCKETS
  end
end
