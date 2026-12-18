namespace Logsum.Tests;

public class TimestampTests
{
    [Fact]
    public void MonthNumberNumbersJanuaryAs1AndDecemberAs12()
    {
        Assert.Equal(1, Timestamp.MonthNumber("Jan"));
        Assert.Equal(10, Timestamp.MonthNumber("Oct"));
        Assert.Equal(12, Timestamp.MonthNumber("Dec"));
    }

    [Fact]
    public void MonthNumberRejectsAnUnknownMonth()
    {
        Support.ThrowsWith<LogParseException>("unknown month \"Foo\"", () => Timestamp.MonthNumber("Foo"));
    }

    [Fact]
    public void MonthNumberIsCaseSensitive()
    {
        Assert.Throws<LogParseException>(() => Timestamp.MonthNumber("oct"));
    }

    [Theory]
    [InlineData(2024, true)]
    [InlineData(2025, false)]
    [InlineData(1900, false)]
    [InlineData(2000, true)]
    [InlineData(2100, false)]
    [InlineData(2400, true)]
    public void IsLeapYear(int year, bool expected)
    {
        Assert.Equal(expected, Timestamp.IsLeapYear(year));
    }

    [Theory]
    [InlineData(2025, 1, 31)]
    [InlineData(2025, 2, 28)]
    [InlineData(2024, 2, 29)]
    [InlineData(2025, 3, 31)]
    [InlineData(2025, 4, 30)]
    [InlineData(2025, 5, 31)]
    [InlineData(2025, 6, 30)]
    [InlineData(2025, 7, 31)]
    [InlineData(2025, 8, 31)]
    [InlineData(2025, 9, 30)]
    [InlineData(2025, 10, 31)]
    [InlineData(2025, 11, 30)]
    [InlineData(2025, 12, 31)]
    public void DaysInMonth(int year, int month, int days)
    {
        Assert.Equal(days, Timestamp.DaysInMonth(year, month));
    }

    [Fact]
    public void CheckRangeReturnsAValueInsideTheRangeEndsIncluded()
    {
        Assert.Equal(0, Timestamp.CheckRange("hour", 0, 0, 23));
        Assert.Equal(23, Timestamp.CheckRange("hour", 23, 0, 23));
        Assert.Equal(5, Timestamp.CheckRange("hour", 5, 0, 23));
    }

    [Fact]
    public void CheckRangeRejectsAValueBelowTheRange()
    {
        Support.ThrowsWith<LogParseException>("day 0 is outside 1 to 31", () => Timestamp.CheckRange("day", 0, 1, 31));
    }

    [Fact]
    public void CheckRangeRejectsAValueAboveTheRange()
    {
        Support.ThrowsWith<LogParseException>("hour 24 is outside 0 to 23", () => Timestamp.CheckRange("hour", 24, 0, 23));
    }

    [Fact]
    public void CheckDayAcceptsTheLastDayOfAMonth()
    {
        Assert.Equal(29, Timestamp.CheckDay(2024, 2, 29));
        Assert.Equal(30, Timestamp.CheckDay(2025, 4, 30));
    }

    [Fact]
    public void CheckDayRejectsADayPastTheEndOfTheMonth()
    {
        Support.ThrowsIncluding<LogParseException>("day 29 is outside 1 to 28", () => Timestamp.CheckDay(2025, 2, 29));
        Support.ThrowsIncluding<LogParseException>("day 31 is outside 1 to 30", () => Timestamp.CheckDay(2025, 4, 31));
    }

    [Fact]
    public void ParseTimestampParsesALogTimestamp()
    {
        Assert.Equal(Support.Stamp(), Timestamp.ParseTimestamp("10/Oct/2025:13:55:36 +0000"));
    }

    [Fact]
    public void ParseTimestampIgnoresTheZoneOffset()
    {
        Assert.Equal(
            Support.Stamp() with { Year = 1970, Month = 1, Day = 1, Hour = 0, Minute = 0, Second = 0 },
            Timestamp.ParseTimestamp("01/Jan/1970:00:00:00 -0700"));
    }

    [Theory]
    [InlineData("")]
    [InlineData("10/Oct/2025 13:55:36 +0000")]
    [InlineData("10/Oct/2025:13:55:36")]
    [InlineData("1/Oct/2025:13:55:36 +0000")]
    [InlineData("10/Oct/2025:13:55:36 0000")]
    public void ParseTimestampRejectsTheMalformedText(string text)
    {
        Support.ThrowsWith<LogParseException>($"bad timestamp \"{text}\"", () => Timestamp.ParseTimestamp(text));
    }

    [Fact]
    public void ParseTimestampRejectsAnUnknownMonth()
    {
        Support.ThrowsIncluding<LogParseException>("unknown month \"Foo\"", () => Timestamp.ParseTimestamp("10/Foo/2025:13:55:36 +0000"));
    }

    [Fact]
    public void ParseTimestampRejectsAYearBefore1970()
    {
        Support.ThrowsIncluding<LogParseException>("year 1969 is outside 1970 to 9999", () => Timestamp.ParseTimestamp("10/Oct/1969:13:55:36 +0000"));
    }

    [Fact]
    public void ParseTimestampRejectsADayHourMinuteOrSecondOutOfRange()
    {
        Support.ThrowsIncluding<LogParseException>("day 31 is outside 1 to 30", () => Timestamp.ParseTimestamp("31/Apr/2025:13:55:36 +0000"));
        Support.ThrowsIncluding<LogParseException>("day 0 is outside 1 to 30", () => Timestamp.ParseTimestamp("00/Apr/2025:13:55:36 +0000"));
        Support.ThrowsIncluding<LogParseException>("hour 24 is outside 0 to 23", () => Timestamp.ParseTimestamp("10/Oct/2025:24:55:36 +0000"));
        Support.ThrowsIncluding<LogParseException>("minute 60 is outside 0 to 59", () => Timestamp.ParseTimestamp("10/Oct/2025:13:60:36 +0000"));
        Support.ThrowsIncluding<LogParseException>("second 60 is outside 0 to 59", () => Timestamp.ParseTimestamp("10/Oct/2025:13:55:60 +0000"));
    }

    [Fact]
    public void ParseTimestampAcceptsTheLastValidValues()
    {
        Assert.Equal(
            Support.Stamp() with { Year = 2024, Month = 2, Day = 29, Hour = 23, Minute = 59, Second = 59 },
            Timestamp.ParseTimestamp("29/Feb/2024:23:59:59 +0000"));
    }

    [Fact]
    public void ParseBoundaryParsesADateAloneAsMidnight()
    {
        Assert.Equal(Support.Stamp() with { Hour = 0, Minute = 0, Second = 0 }, Timestamp.ParseBoundary("2025-10-10"));
    }

    [Fact]
    public void ParseBoundaryParsesADateAndATime()
    {
        Assert.Equal(Support.Stamp() with { Second = 0 }, Timestamp.ParseBoundary("2025-10-10T13:55"));
    }

    [Fact]
    public void ParseBoundaryParsesADateATimeAndSeconds()
    {
        Assert.Equal(Support.Stamp(), Timestamp.ParseBoundary("2025-10-10T13:55:36"));
    }

    [Fact]
    public void ParseBoundaryRejectsTextThatIsNotATime()
    {
        Support.ThrowsWith<UsageException>(
            "bad time \"yesterday\"; write YYYY-MM-DD or YYYY-MM-DDTHH:MM[:SS]",
            () => Timestamp.ParseBoundary("yesterday"));
    }

    [Fact]
    public void ParseBoundaryRejectsAValueOutOfRangeAsAUsageError()
    {
        Support.ThrowsWith<UsageException>("bad time \"2025-13-01\": month 13 is outside 1 to 12", () => Timestamp.ParseBoundary("2025-13-01"));
        Support.ThrowsWith<UsageException>("bad time \"2025-00-01\": month 0 is outside 1 to 12", () => Timestamp.ParseBoundary("2025-00-01"));
        Support.ThrowsIncluding<UsageException>("bad time \"2025-02-30\": day 30 is outside 1 to 28", () => Timestamp.ParseBoundary("2025-02-30"));
        Support.ThrowsIncluding<UsageException>("bad time \"2025-10-10T24:00\": hour 24 is outside 0 to 23", () => Timestamp.ParseBoundary("2025-10-10T24:00"));
        Support.ThrowsIncluding<UsageException>("minute 60 is outside 0 to 59", () => Timestamp.ParseBoundary("2025-10-10T23:60"));
        Support.ThrowsIncluding<UsageException>("second 60 is outside 0 to 59", () => Timestamp.ParseBoundary("2025-10-10T23:59:60"));
    }

    [Fact]
    public void ParseBoundaryAcceptsTheLastValidValues()
    {
        Assert.Equal(
            Support.Stamp() with { Month = 12, Day = 31, Hour = 23, Minute = 59, Second = 59 },
            Timestamp.ParseBoundary("2025-12-31T23:59:59"));
        Assert.Equal(
            Support.Stamp() with { Month = 1, Day = 1, Hour = 0, Minute = 0, Second = 0 },
            Timestamp.ParseBoundary("2025-01-01"));
    }

    [Fact]
    public void TimestampKeyBuildsAKeyThatSortsLikeTime()
    {
        Assert.Equal(20251010135536L, Timestamp.TimestampKey(Support.Stamp()));
        Assert.Equal(20250102030405L, Timestamp.TimestampKey(Support.Stamp() with { Month = 1, Day = 2, Hour = 3, Minute = 4, Second = 5 }));
    }

    [Fact]
    public void CompareTimestampsComparesByEveryFieldMostSignificantFirst()
    {
        Assert.Equal(0, Timestamp.CompareTimestamps(Support.Stamp(), Support.Stamp()));
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Second = 37 }, Support.Stamp()) > 0);
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Minute = 54 }, Support.Stamp()) < 0);
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Hour = 14 }, Support.Stamp() with { Minute = 0 }) > 0);
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Day = 9 }, Support.Stamp() with { Hour = 23 }) < 0);
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Month = 11 }, Support.Stamp() with { Day = 31 }) > 0);
        Assert.True(Timestamp.CompareTimestamps(Support.Stamp() with { Year = 2024 }, Support.Stamp() with { Month = 12 }) < 0);
    }

    [Fact]
    public void EpochArithmeticCountsTheDaysBeforeAYearFrom1970()
    {
        Assert.Equal(0, Timestamp.DaysBeforeYear(1970));
        Assert.Equal(365, Timestamp.DaysBeforeYear(1971));
        Assert.Equal(365 + 365 + 366, Timestamp.DaysBeforeYear(1973));
    }

    [Fact]
    public void EpochArithmeticCountsTheDaysBeforeAMonth()
    {
        Assert.Equal(0, Timestamp.DaysBeforeMonth(2025, 1));
        Assert.Equal(59, Timestamp.DaysBeforeMonth(2025, 3));
        Assert.Equal(60, Timestamp.DaysBeforeMonth(2024, 3));
    }

    [Fact]
    public void EpochArithmeticConvertsATimestampToEpochSeconds()
    {
        Assert.Equal(0L, Timestamp.ToEpochSeconds(Support.Stamp() with { Year = 1970, Month = 1, Day = 1, Hour = 0, Minute = 0, Second = 0 }));
        Assert.Equal(90061L, Timestamp.ToEpochSeconds(Support.Stamp() with { Year = 1970, Month = 1, Day = 2, Hour = 1, Minute = 1, Second = 1 }));
        Assert.Equal(1760104536L, Timestamp.ToEpochSeconds(Support.Stamp()));
    }

    [Fact]
    public void EpochArithmeticNamesTheWeekday()
    {
        Assert.Equal("Thu", Timestamp.WeekdayName(Support.Stamp() with { Year = 1970, Month = 1, Day = 1 }));
        Assert.Equal("Fri", Timestamp.WeekdayName(Support.Stamp()));
        Assert.Equal("Sat", Timestamp.WeekdayName(Support.Stamp() with { Day = 11 }));
        Assert.Equal("Sun", Timestamp.WeekdayName(Support.Stamp() with { Day = 12 }));
        Assert.Equal("Mon", Timestamp.WeekdayName(Support.Stamp() with { Day = 13 }));
        Assert.Equal("Tue", Timestamp.WeekdayName(Support.Stamp() with { Day = 14 }));
        Assert.Equal("Wed", Timestamp.WeekdayName(Support.Stamp() with { Day = 15 }));
        Assert.Equal("Thu", Timestamp.WeekdayName(Support.Stamp() with { Day = 16 }));
    }

    [Fact]
    public void PadPadsWithZerosToAWidth()
    {
        Assert.Equal("05", Timestamp.Pad(5, 2));
        Assert.Equal("2025", Timestamp.Pad(2025, 4));
        Assert.Equal("0007", Timestamp.Pad(7, 4));
    }

    [Fact]
    public void BucketLabelLabelsByMinute()
    {
        Assert.Equal("2025-10-10 03:04", Timestamp.BucketLabel(Support.Stamp() with { Hour = 3, Minute = 4 }, "minute"));
    }

    [Fact]
    public void BucketLabelLabelsByHour()
    {
        Assert.Equal("2025-10-10 03:00", Timestamp.BucketLabel(Support.Stamp() with { Hour = 3 }, "hour"));
    }

    [Fact]
    public void BucketLabelLabelsByDay()
    {
        Assert.Equal("2025-02-03", Timestamp.BucketLabel(Support.Stamp() with { Month = 2, Day = 3 }, "day"));
    }

    [Fact]
    public void BucketLabelLabelsByMonth()
    {
        Assert.Equal("2025-02", Timestamp.BucketLabel(Support.Stamp() with { Month = 2 }, "month"));
    }

    [Fact]
    public void BucketLabelListsTheBuckets()
    {
        Assert.Equal(["minute", "hour", "day", "month"], Timestamp.Buckets);
    }
}
