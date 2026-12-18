namespace Logsum.Tests;

public class FormatTests
{
    [Fact]
    public void FormatBytesUsesTheLargestUnitBelow1024OfTheNext()
    {
        Assert.Equal("0 B", Format.FormatBytes(0));
        Assert.Equal("1023 B", Format.FormatBytes(1023));
        Assert.Equal("1.0 KiB", Format.FormatBytes(1024));
        Assert.Equal("1.5 KiB", Format.FormatBytes(1536));
        Assert.Equal("1024.0 KiB", Format.FormatBytes(1024 * 1024 - 1));
        Assert.Equal("1.0 MiB", Format.FormatBytes(1024 * 1024));
        Assert.Equal("5.0 MiB", Format.FormatBytes(5 * 1024 * 1024));
        Assert.Equal("1024.0 MiB", Format.FormatBytes(1024 * 1024 * 1024 - 1));
        Assert.Equal("1.0 GiB", Format.FormatBytes(1024 * 1024 * 1024));
        Assert.Equal("3.0 GiB", Format.FormatBytes(3L * 1024 * 1024 * 1024));
    }

    [Fact]
    public void FormatPercentGivesOneDecimal()
    {
        Assert.Equal("33.3%", Format.FormatPercent(1, 3));
        Assert.Equal("100.0%", Format.FormatPercent(1, 1));
        Assert.Equal("0.0%", Format.FormatPercent(0, 5));
    }

    [Fact]
    public void FormatPercentGives0Point0PercentOfNothing()
    {
        Assert.Equal("0.0%", Format.FormatPercent(0, 0));
    }

    [Fact]
    public void FormatSecondsUsesMillisecondsBelowOneSecond()
    {
        Assert.Equal("0 ms", Format.FormatSeconds(0));
        Assert.Equal("123 ms", Format.FormatSeconds(0.1234));
        Assert.Equal("1000 ms", Format.FormatSeconds(0.9996));
    }

    [Fact]
    public void FormatSecondsUsesSecondsFromOneSecond()
    {
        Assert.Equal("1.00 s", Format.FormatSeconds(1));
        Assert.Equal("12.50 s", Format.FormatSeconds(12.5));
        Assert.Equal("2.50 s", Format.FormatSeconds(2.5));
    }

    [Fact]
    public void FormatDurationShowsSecondsMinutesOrHoursAsNeeded()
    {
        Assert.Equal("0s", Format.FormatDuration(0));
        Assert.Equal("59s", Format.FormatDuration(59));
        Assert.Equal("1m 00s", Format.FormatDuration(60));
        Assert.Equal("2m 05s", Format.FormatDuration(125));
        Assert.Equal("59m 59s", Format.FormatDuration(3599));
        Assert.Equal("1h 00m 00s", Format.FormatDuration(3600));
        Assert.Equal("1h 01m 01s", Format.FormatDuration(3661));
        Assert.Equal("10h 59m 59s", Format.FormatDuration(36000 + 59 * 60 + 59));
    }

    [Fact]
    public void BarScalesACountToAWidth()
    {
        Assert.Equal(new string('#', 10), Format.Bar(5, 10, 20));
        Assert.Equal(new string('#', 20), Format.Bar(10, 10, 20));
        Assert.Equal("", Format.Bar(0, 10, 20));
        Assert.Equal("#######", Format.Bar(1, 3, 20));
    }

    [Fact]
    public void BarIsEmptyWhenTheMostIs0()
    {
        Assert.Equal("", Format.Bar(0, 0, 20));
    }

    [Fact]
    public void PaddingPadsOnTheLeftAndOnTheRight()
    {
        Assert.Equal("  ab", Format.PadLeft("ab", 4));
        Assert.Equal("ab  ", Format.PadRight("ab", 4));
        Assert.Equal("abcd", Format.PadLeft("abcd", 2));
    }

    [Fact]
    public void CsvFieldQuotesAFieldOnlyWhenItNeedsIt()
    {
        Assert.Equal("plain", Format.CsvField("plain"));
        Assert.Equal("\"a,b\"", Format.CsvField("a,b"));
        Assert.Equal("\"say \"\"hi\"\"\"", Format.CsvField("say \"hi\""));
        Assert.Equal("\"a\nb\"", Format.CsvField("a\nb"));
        Assert.Equal("", Format.CsvField(""));
    }

    [Fact]
    public void MarkdownCellEscapesThePipe()
    {
        Assert.Equal("a\\|b\\|c", Format.MarkdownCell("a|b|c"));
        Assert.Equal("plain", Format.MarkdownCell("plain"));
    }
}
