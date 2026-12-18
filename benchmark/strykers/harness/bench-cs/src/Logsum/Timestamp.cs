using System.Globalization;
using System.Text.RegularExpressions;

namespace Logsum;

public static class Timestamp
{
    public static readonly string[] Months =
    [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ];

    public const int MinYear = 1970;

    public static readonly string[] Buckets = ["minute", "hour", "day", "month"];

    private static readonly Regex LogPattern = new Regex(
        @"^([0-9]{2})/([A-Za-z]{3})/([0-9]{4}):([0-9]{2}):([0-9]{2}):([0-9]{2}) ([+-][0-9]{4})\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex BoundaryPattern = new Regex(
        @"^([0-9]{4})-([0-9]{2})-([0-9]{2})(?:T([0-9]{2}):([0-9]{2})(?::([0-9]{2}))?)?\z",
        RegexOptions.CultureInvariant);

    public static int MonthNumber(string name)
    {
        var index = Array.IndexOf(Months, name);
        if (index == -1)
        {
            throw new LogParseException($"unknown month \"{name}\"");
        }
        return index + 1;
    }

    public static bool IsLeapYear(int year)
    {
        if (year % 400 == 0)
        {
            return true;
        }
        if (year % 100 == 0)
        {
            return false;
        }
        return year % 4 == 0;
    }

    public static int DaysInMonth(int year, int month)
    {
        if (month == 2)
        {
            return IsLeapYear(year) ? 29 : 28;
        }
        if (month == 4 || month == 6 || month == 9 || month == 11)
        {
            return 30;
        }
        return 31;
    }

    public static int CheckRange(string label, int value, int min, int max)
    {
        if (value < min || value > max)
        {
            throw new LogParseException($"{label} {value} is outside {min} to {max}");
        }
        return value;
    }

    public static int CheckDay(int year, int month, int day)
    {
        return CheckRange("day", day, 1, DaysInMonth(year, month));
    }

    public static Stamp ParseTimestamp(string text)
    {
        var match = LogPattern.Match(text);
        if (!match.Success)
        {
            throw new LogParseException($"bad timestamp \"{text}\"");
        }
        var year = CheckRange("year", int.Parse(match.Groups[3].Value, CultureInfo.InvariantCulture), MinYear, 9999);
        var month = MonthNumber(match.Groups[2].Value);
        return new Stamp(
            year,
            month,
            CheckDay(year, month, int.Parse(match.Groups[1].Value, CultureInfo.InvariantCulture)),
            CheckRange("hour", int.Parse(match.Groups[4].Value, CultureInfo.InvariantCulture), 0, 23),
            CheckRange("minute", int.Parse(match.Groups[5].Value, CultureInfo.InvariantCulture), 0, 59),
            CheckRange("second", int.Parse(match.Groups[6].Value, CultureInfo.InvariantCulture), 0, 59));
    }

    public static int BoundaryField(string text, string label, int value, int min, int max)
    {
        if (value < min || value > max)
        {
            throw new UsageException($"bad time \"{text}\": {label} {value} is outside {min} to {max}");
        }
        return value;
    }

    public static Stamp ParseBoundary(string text)
    {
        var match = BoundaryPattern.Match(text);
        if (!match.Success)
        {
            throw new UsageException($"bad time \"{text}\"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]");
        }
        var year = int.Parse(match.Groups[1].Value, CultureInfo.InvariantCulture);
        var month = BoundaryField(text, "month", int.Parse(match.Groups[2].Value, CultureInfo.InvariantCulture), 1, 12);
        return new Stamp(
            year,
            month,
            BoundaryField(text, "day", int.Parse(match.Groups[3].Value, CultureInfo.InvariantCulture), 1, DaysInMonth(year, month)),
            BoundaryField(text, "hour", int.Parse(match.Groups[4].Success ? match.Groups[4].Value : "0", CultureInfo.InvariantCulture), 0, 23),
            BoundaryField(text, "minute", int.Parse(match.Groups[5].Success ? match.Groups[5].Value : "0", CultureInfo.InvariantCulture), 0, 59),
            BoundaryField(text, "second", int.Parse(match.Groups[6].Success ? match.Groups[6].Value : "0", CultureInfo.InvariantCulture), 0, 59));
    }

    public static long TimestampKey(Stamp timestamp)
    {
        var date = timestamp.Year * 10000 + timestamp.Month * 100 + timestamp.Day;
        var time = timestamp.Hour * 10000 + timestamp.Minute * 100 + timestamp.Second;
        return date * 1000000L + time;
    }

    public static int DaysBeforeYear(int year)
    {
        var days = 0;
        for (var current = MinYear; current < year; current += 1)
        {
            days += IsLeapYear(current) ? 366 : 365;
        }
        return days;
    }

    public static int DaysBeforeMonth(int year, int month)
    {
        var days = 0;
        for (var current = 1; current < month; current += 1)
        {
            days += DaysInMonth(year, current);
        }
        return days;
    }

    public static long ToEpochSeconds(Stamp timestamp)
    {
        long days =
            DaysBeforeYear(timestamp.Year) +
            DaysBeforeMonth(timestamp.Year, timestamp.Month) +
            (timestamp.Day - 1);
        return days * 86400 + timestamp.Hour * 3600 + timestamp.Minute * 60 + timestamp.Second;
    }

    public static readonly string[] Weekdays = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"];

    public static string WeekdayName(Stamp timestamp)
    {
        var days = ToEpochSeconds(timestamp) / 86400;
        return Weekdays[days % 7];
    }

    public static long CompareTimestamps(Stamp a, Stamp b)
    {
        return TimestampKey(a) - TimestampKey(b);
    }

    public static string Pad(int value, int width)
    {
        return value.ToString(CultureInfo.InvariantCulture).PadLeft(width, '0');
    }

    public static string BucketLabel(Stamp timestamp, string bucket)
    {
        var month = $"{Pad(timestamp.Year, 4)}-{Pad(timestamp.Month, 2)}";
        var day = $"{month}-{Pad(timestamp.Day, 2)}";
        var hour = $"{day} {Pad(timestamp.Hour, 2)}:00";
        if (bucket == "month")
        {
            return month;
        }
        if (bucket == "day")
        {
            return day;
        }
        if (bucket == "hour")
        {
            return hour;
        }
        return $"{day} {Pad(timestamp.Hour, 2)}:{Pad(timestamp.Minute, 2)}";
    }
}
