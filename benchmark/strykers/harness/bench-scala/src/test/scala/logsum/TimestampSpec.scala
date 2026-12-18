package logsum

import org.scalatest.funspec.AnyFunSpec
import Timestamps.*
import Support.*

class TimestampSpec extends AnyFunSpec {
  describe("monthNumber") {
    it("numbers January as 1 and December as 12") {
      assert(monthNumber("Jan") == 1)
      assert(monthNumber("Oct") == 10)
      assert(monthNumber("Dec") == 12)
    }

    it("rejects an unknown month") {
      throwsWith[LogParseError]("unknown month \"Foo\"") { monthNumber("Foo") }
    }

    it("is case sensitive") {
      intercept[LogParseError] { monthNumber("oct") }
    }
  }

  describe("isLeapYear") {
    for ((year, expected) <- Seq(
      2024 -> true,
      2025 -> false,
      1900 -> false,
      2000 -> true,
      2100 -> false,
      2400 -> true,
    )) {
      it(s"year $year is leap: $expected") {
        assert(isLeapYear(year) == expected)
      }
    }
  }

  describe("daysInMonth") {
    for ((year, month, days) <- Seq(
      (2025, 1, 31),
      (2025, 2, 28),
      (2024, 2, 29),
      (2025, 3, 31),
      (2025, 4, 30),
      (2025, 5, 31),
      (2025, 6, 30),
      (2025, 7, 31),
      (2025, 8, 31),
      (2025, 9, 30),
      (2025, 10, 31),
      (2025, 11, 30),
      (2025, 12, 31),
    )) {
      it(s"$year month $month has $days days") {
        assert(daysInMonth(year, month) == days)
      }
    }
  }

  describe("checkRange") {
    it("returns a value inside the range, ends included") {
      assert(checkRange("hour", 0, 0, 23) == 0)
      assert(checkRange("hour", 23, 0, 23) == 23)
      assert(checkRange("hour", 5, 0, 23) == 5)
    }

    it("rejects a value below the range") {
      throwsWith[LogParseError]("day 0 is outside 1 to 31") { checkRange("day", 0, 1, 31) }
    }

    it("rejects a value above the range") {
      throwsWith[LogParseError]("hour 24 is outside 0 to 23") { checkRange("hour", 24, 0, 23) }
    }
  }

  describe("checkDay") {
    it("accepts the last day of a month") {
      assert(checkDay(2024, 2, 29) == 29)
      assert(checkDay(2025, 4, 30) == 30)
    }

    it("rejects a day past the end of the month") {
      throwsIncluding("day 29 is outside 1 to 28") { checkDay(2025, 2, 29) }
      throwsIncluding("day 31 is outside 1 to 30") { checkDay(2025, 4, 31) }
    }
  }

  describe("parseTimestamp") {
    it("parses a log timestamp") {
      assert(parseTimestamp("10/Oct/2025:13:55:36 +0000") == stamp())
    }

    it("ignores the zone offset") {
      assert(parseTimestamp("01/Jan/1970:00:00:00 -0700") ==
        stamp(year = 1970, month = 1, day = 1, hour = 0, minute = 0, second = 0))
    }

    for (text <- Seq("", "10/Oct/2025 13:55:36 +0000", "10/Oct/2025:13:55:36", "1/Oct/2025:13:55:36 +0000", "10/Oct/2025:13:55:36 0000")) {
      it(s"rejects the malformed text \"$text\"") {
        throwsWith[LogParseError](s"bad timestamp \"$text\"") { parseTimestamp(text) }
      }
    }

    it("rejects an unknown month") {
      throwsIncluding("unknown month \"Foo\"") { parseTimestamp("10/Foo/2025:13:55:36 +0000") }
    }

    it("rejects a year before 1970") {
      throwsIncluding("year 1969 is outside 1970 to 9999") { parseTimestamp("10/Oct/1969:13:55:36 +0000") }
    }

    it("rejects a day, hour, minute, or second out of range") {
      throwsIncluding("day 31 is outside 1 to 30") { parseTimestamp("31/Apr/2025:13:55:36 +0000") }
      throwsIncluding("day 0 is outside 1 to 30") { parseTimestamp("00/Apr/2025:13:55:36 +0000") }
      throwsIncluding("hour 24 is outside 0 to 23") { parseTimestamp("10/Oct/2025:24:55:36 +0000") }
      throwsIncluding("minute 60 is outside 0 to 59") { parseTimestamp("10/Oct/2025:13:60:36 +0000") }
      throwsIncluding("second 60 is outside 0 to 59") { parseTimestamp("10/Oct/2025:13:55:60 +0000") }
    }

    it("accepts the last valid values") {
      assert(parseTimestamp("29/Feb/2024:23:59:59 +0000") ==
        stamp(year = 2024, month = 2, day = 29, hour = 23, minute = 59, second = 59))
    }
  }

  describe("parseBoundary") {
    it("parses a date alone as midnight") {
      assert(parseBoundary("2025-10-10") == stamp(hour = 0, minute = 0, second = 0))
    }

    it("parses a date and a time") {
      assert(parseBoundary("2025-10-10T13:55") == stamp(second = 0))
    }

    it("parses a date, a time, and seconds") {
      assert(parseBoundary("2025-10-10T13:55:36") == stamp())
    }

    it("rejects text that is not a time") {
      throwsWith[UsageError]("bad time \"yesterday\"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]") { parseBoundary("yesterday") }
    }

    it("rejects a value out of range as a usage error") {
      throwsWith[UsageError]("bad time \"2025-13-01\": month 13 is outside 1 to 12") { parseBoundary("2025-13-01") }
      throwsWith[UsageError]("bad time \"2025-00-01\": month 0 is outside 1 to 12") { parseBoundary("2025-00-01") }
      throwsIncluding("bad time \"2025-02-30\": day 30 is outside 1 to 28") { parseBoundary("2025-02-30") }
      throwsIncluding("bad time \"2025-10-10T24:00\": hour 24 is outside 0 to 23") { parseBoundary("2025-10-10T24:00") }
      throwsIncluding("minute 60 is outside 0 to 59") { parseBoundary("2025-10-10T23:60") }
      throwsIncluding("second 60 is outside 0 to 59") { parseBoundary("2025-10-10T23:59:60") }
    }

    it("accepts the last valid values") {
      assert(parseBoundary("2025-12-31T23:59:59") ==
        stamp(month = 12, day = 31, hour = 23, minute = 59, second = 59))
      assert(parseBoundary("2025-01-01") == stamp(month = 1, day = 1, hour = 0, minute = 0, second = 0))
    }
  }

  describe("timestampKey and compareTimestamps") {
    it("builds a key that sorts like time") {
      assert(timestampKey(stamp()) == 20251010135536L)
      assert(timestampKey(stamp(month = 1, day = 2, hour = 3, minute = 4, second = 5)) == 20250102030405L)
    }

    it("compares by every field, most significant first") {
      assert(compareTimestamps(stamp(), stamp()) == 0)
      assert(compareTimestamps(stamp(second = 37), stamp()) > 0)
      assert(compareTimestamps(stamp(minute = 54), stamp()) < 0)
      assert(compareTimestamps(stamp(hour = 14), stamp(minute = 0)) > 0)
      assert(compareTimestamps(stamp(day = 9), stamp(hour = 23)) < 0)
      assert(compareTimestamps(stamp(month = 11), stamp(day = 31)) > 0)
      assert(compareTimestamps(stamp(year = 2024), stamp(month = 12)) < 0)
    }
  }

  describe("epoch arithmetic") {
    it("counts the days before a year from 1970") {
      assert(daysBeforeYear(1970) == 0)
      assert(daysBeforeYear(1971) == 365)
      assert(daysBeforeYear(1973) == 365 + 365 + 366)
    }

    it("counts the days before a month") {
      assert(daysBeforeMonth(2025, 1) == 0)
      assert(daysBeforeMonth(2025, 3) == 59)
      assert(daysBeforeMonth(2024, 3) == 60)
    }

    it("converts a timestamp to epoch seconds") {
      assert(toEpochSeconds(stamp(year = 1970, month = 1, day = 1, hour = 0, minute = 0, second = 0)) == 0)
      assert(toEpochSeconds(stamp(year = 1970, month = 1, day = 2, hour = 1, minute = 1, second = 1)) == 90061)
      assert(toEpochSeconds(stamp()) == 1760104536)
    }

    it("names the weekday") {
      assert(weekdayName(stamp(year = 1970, month = 1, day = 1)) == "Thu")
      assert(weekdayName(stamp()) == "Fri")
      assert(weekdayName(stamp(day = 11)) == "Sat")
      assert(weekdayName(stamp(day = 12)) == "Sun")
      assert(weekdayName(stamp(day = 13)) == "Mon")
      assert(weekdayName(stamp(day = 14)) == "Tue")
      assert(weekdayName(stamp(day = 15)) == "Wed")
      assert(weekdayName(stamp(day = 16)) == "Thu")
    }
  }

  describe("pad") {
    it("pads with zeros to a width") {
      assert(pad(5, 2) == "05")
      assert(pad(2025, 4) == "2025")
      assert(pad(7, 4) == "0007")
    }
  }

  describe("bucketLabel") {
    it("labels by minute") {
      assert(bucketLabel(stamp(hour = 3, minute = 4), "minute") == "2025-10-10 03:04")
    }

    it("labels by hour") {
      assert(bucketLabel(stamp(hour = 3), "hour") == "2025-10-10 03:00")
    }

    it("labels by day") {
      assert(bucketLabel(stamp(month = 2, day = 3), "day") == "2025-02-03")
    }

    it("labels by month") {
      assert(bucketLabel(stamp(month = 2), "month") == "2025-02")
    }

    it("lists the buckets") {
      assert(BUCKETS == Seq("minute", "hour", "day", "month"))
    }
  }
}
