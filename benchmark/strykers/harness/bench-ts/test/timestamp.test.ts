import { describe, expect, it } from "vitest";
import { LogParseError, UsageError } from "../src/errors.js";
import {
  BUCKETS,
  bucketLabel,
  checkDay,
  checkRange,
  compareTimestamps,
  daysBeforeMonth,
  daysBeforeYear,
  daysInMonth,
  isLeapYear,
  monthNumber,
  pad,
  parseBoundary,
  parseTimestamp,
  timestampKey,
  toEpochSeconds,
  weekdayName,
} from "../src/timestamp.js";
import { stamp } from "./support.js";

describe("monthNumber", () => {
  it("numbers January as 1 and December as 12", () => {
    expect(monthNumber("Jan")).toBe(1);
    expect(monthNumber("Oct")).toBe(10);
    expect(monthNumber("Dec")).toBe(12);
  });

  it("rejects an unknown month", () => {
    expect(() => monthNumber("Foo")).toThrow(new LogParseError('unknown month "Foo"'));
  });

  it("is case sensitive", () => {
    expect(() => monthNumber("oct")).toThrow(LogParseError);
  });
});

describe("isLeapYear", () => {
  it.each([
    [2024, true],
    [2025, false],
    [1900, false],
    [2000, true],
    [2100, false],
    [2400, true],
  ])("year %i is leap: %s", (year, expected) => {
    expect(isLeapYear(year)).toBe(expected);
  });
});

describe("daysInMonth", () => {
  it.each([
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
    [2025, 12, 31],
  ])("%i month %i has %i days", (year, month, days) => {
    expect(daysInMonth(year, month)).toBe(days);
  });
});

describe("checkRange", () => {
  it("returns a value inside the range, ends included", () => {
    expect(checkRange("hour", 0, 0, 23)).toBe(0);
    expect(checkRange("hour", 23, 0, 23)).toBe(23);
    expect(checkRange("hour", 5, 0, 23)).toBe(5);
  });

  it("rejects a value below the range", () => {
    expect(() => checkRange("day", 0, 1, 31)).toThrow(new LogParseError("day 0 is outside 1 to 31"));
  });

  it("rejects a value above the range", () => {
    expect(() => checkRange("hour", 24, 0, 23)).toThrow(new LogParseError("hour 24 is outside 0 to 23"));
  });
});

describe("checkDay", () => {
  it("accepts the last day of a month", () => {
    expect(checkDay(2024, 2, 29)).toBe(29);
    expect(checkDay(2025, 4, 30)).toBe(30);
  });

  it("rejects a day past the end of the month", () => {
    expect(() => checkDay(2025, 2, 29)).toThrow("day 29 is outside 1 to 28");
    expect(() => checkDay(2025, 4, 31)).toThrow("day 31 is outside 1 to 30");
  });
});

describe("parseTimestamp", () => {
  it("parses a log timestamp", () => {
    expect(parseTimestamp("10/Oct/2025:13:55:36 +0000")).toEqual(stamp());
  });

  it("ignores the zone offset", () => {
    expect(parseTimestamp("01/Jan/1970:00:00:00 -0700")).toEqual(
      stamp({ year: 1970, month: 1, day: 1, hour: 0, minute: 0, second: 0 }),
    );
  });

  it.each(["", "10/Oct/2025 13:55:36 +0000", "10/Oct/2025:13:55:36", "1/Oct/2025:13:55:36 +0000", "10/Oct/2025:13:55:36 0000"])(
    "rejects the malformed text %j",
    (text) => {
      expect(() => parseTimestamp(text)).toThrow(new LogParseError(`bad timestamp "${text}"`));
    },
  );

  it("rejects an unknown month", () => {
    expect(() => parseTimestamp("10/Foo/2025:13:55:36 +0000")).toThrow('unknown month "Foo"');
  });

  it("rejects a year before 1970", () => {
    expect(() => parseTimestamp("10/Oct/1969:13:55:36 +0000")).toThrow("year 1969 is outside 1970 to 9999");
  });

  it("rejects a day, hour, minute, or second out of range", () => {
    expect(() => parseTimestamp("31/Apr/2025:13:55:36 +0000")).toThrow("day 31 is outside 1 to 30");
    expect(() => parseTimestamp("00/Apr/2025:13:55:36 +0000")).toThrow("day 0 is outside 1 to 30");
    expect(() => parseTimestamp("10/Oct/2025:24:55:36 +0000")).toThrow("hour 24 is outside 0 to 23");
    expect(() => parseTimestamp("10/Oct/2025:13:60:36 +0000")).toThrow("minute 60 is outside 0 to 59");
    expect(() => parseTimestamp("10/Oct/2025:13:55:60 +0000")).toThrow("second 60 is outside 0 to 59");
  });

  it("accepts the last valid values", () => {
    expect(parseTimestamp("29/Feb/2024:23:59:59 +0000")).toEqual(
      stamp({ year: 2024, month: 2, day: 29, hour: 23, minute: 59, second: 59 }),
    );
  });
});

describe("parseBoundary", () => {
  it("parses a date alone as midnight", () => {
    expect(parseBoundary("2025-10-10")).toEqual(stamp({ hour: 0, minute: 0, second: 0 }));
  });

  it("parses a date and a time", () => {
    expect(parseBoundary("2025-10-10T13:55")).toEqual(stamp({ second: 0 }));
  });

  it("parses a date, a time, and seconds", () => {
    expect(parseBoundary("2025-10-10T13:55:36")).toEqual(stamp());
  });

  it("rejects text that is not a time", () => {
    expect(() => parseBoundary("yesterday")).toThrow(
      new UsageError('bad time "yesterday"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]'),
    );
  });

  it("rejects a value out of range as a usage error", () => {
    expect(() => parseBoundary("2025-13-01")).toThrow(new UsageError('bad time "2025-13-01": month 13 is outside 1 to 12'));
    expect(() => parseBoundary("2025-00-01")).toThrow(new UsageError('bad time "2025-00-01": month 0 is outside 1 to 12'));
    expect(() => parseBoundary("2025-02-30")).toThrow('bad time "2025-02-30": day 30 is outside 1 to 28');
    expect(() => parseBoundary("2025-10-10T24:00")).toThrow('bad time "2025-10-10T24:00": hour 24 is outside 0 to 23');
    expect(() => parseBoundary("2025-10-10T23:60")).toThrow("minute 60 is outside 0 to 59");
    expect(() => parseBoundary("2025-10-10T23:59:60")).toThrow("second 60 is outside 0 to 59");
  });

  it("accepts the last valid values", () => {
    expect(parseBoundary("2025-12-31T23:59:59")).toEqual(
      stamp({ month: 12, day: 31, hour: 23, minute: 59, second: 59 }),
    );
    expect(parseBoundary("2025-01-01")).toEqual(stamp({ month: 1, day: 1, hour: 0, minute: 0, second: 0 }));
  });
});

describe("timestampKey and compareTimestamps", () => {
  it("builds a key that sorts like time", () => {
    expect(timestampKey(stamp())).toBe(20251010135536);
    expect(timestampKey(stamp({ month: 1, day: 2, hour: 3, minute: 4, second: 5 }))).toBe(20250102030405);
  });

  it("compares by every field, most significant first", () => {
    expect(compareTimestamps(stamp(), stamp())).toBe(0);
    expect(compareTimestamps(stamp({ second: 37 }), stamp())).toBeGreaterThan(0);
    expect(compareTimestamps(stamp({ minute: 54 }), stamp())).toBeLessThan(0);
    expect(compareTimestamps(stamp({ hour: 14 }), stamp({ minute: 0 }))).toBeGreaterThan(0);
    expect(compareTimestamps(stamp({ day: 9 }), stamp({ hour: 23 }))).toBeLessThan(0);
    expect(compareTimestamps(stamp({ month: 11 }), stamp({ day: 31 }))).toBeGreaterThan(0);
    expect(compareTimestamps(stamp({ year: 2024 }), stamp({ month: 12 }))).toBeLessThan(0);
  });
});

describe("epoch arithmetic", () => {
  it("counts the days before a year from 1970", () => {
    expect(daysBeforeYear(1970)).toBe(0);
    expect(daysBeforeYear(1971)).toBe(365);
    expect(daysBeforeYear(1973)).toBe(365 + 365 + 366);
  });

  it("counts the days before a month", () => {
    expect(daysBeforeMonth(2025, 1)).toBe(0);
    expect(daysBeforeMonth(2025, 3)).toBe(59);
    expect(daysBeforeMonth(2024, 3)).toBe(60);
  });

  it("converts a timestamp to epoch seconds", () => {
    expect(toEpochSeconds(stamp({ year: 1970, month: 1, day: 1, hour: 0, minute: 0, second: 0 }))).toBe(0);
    expect(toEpochSeconds(stamp({ year: 1970, month: 1, day: 2, hour: 1, minute: 1, second: 1 }))).toBe(90061);
    expect(toEpochSeconds(stamp())).toBe(1760104536);
  });

  it("names the weekday", () => {
    expect(weekdayName(stamp({ year: 1970, month: 1, day: 1 }))).toBe("Thu");
    expect(weekdayName(stamp())).toBe("Fri");
    expect(weekdayName(stamp({ day: 11 }))).toBe("Sat");
    expect(weekdayName(stamp({ day: 12 }))).toBe("Sun");
    expect(weekdayName(stamp({ day: 13 }))).toBe("Mon");
    expect(weekdayName(stamp({ day: 14 }))).toBe("Tue");
    expect(weekdayName(stamp({ day: 15 }))).toBe("Wed");
    expect(weekdayName(stamp({ day: 16 }))).toBe("Thu");
  });
});

describe("pad", () => {
  it("pads with zeros to a width", () => {
    expect(pad(5, 2)).toBe("05");
    expect(pad(2025, 4)).toBe("2025");
    expect(pad(7, 4)).toBe("0007");
  });
});

describe("bucketLabel", () => {
  it("labels by minute", () => {
    expect(bucketLabel(stamp({ hour: 3, minute: 4 }), "minute")).toBe("2025-10-10 03:04");
  });

  it("labels by hour", () => {
    expect(bucketLabel(stamp({ hour: 3 }), "hour")).toBe("2025-10-10 03:00");
  });

  it("labels by day", () => {
    expect(bucketLabel(stamp({ month: 2, day: 3 }), "day")).toBe("2025-02-03");
  });

  it("labels by month", () => {
    expect(bucketLabel(stamp({ month: 2 }), "month")).toBe("2025-02");
  });

  it("lists the buckets", () => {
    expect(BUCKETS).toEqual(["minute", "hour", "day", "month"]);
  });
});
