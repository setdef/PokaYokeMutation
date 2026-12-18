namespace Logsum.Tests;

public class FiltersTests
{
    private static FilterSet MakeFilters()
    {
        return new FilterSet([], [], [], "", 0, false, null, null);
    }

    [Fact]
    public void CheckStatusPatternAcceptsACodeOrAClass()
    {
        Assert.Equal("404", Filters.CheckStatusPattern("404"));
        Assert.Equal("5xx", Filters.CheckStatusPattern("5xx"));
        Assert.Equal("100", Filters.CheckStatusPattern("100"));
        Assert.Equal("599", Filters.CheckStatusPattern("599"));
    }

    [Theory]
    [InlineData("")]
    [InlineData("6xx")]
    [InlineData("0xx")]
    [InlineData("600")]
    [InlineData("99")]
    [InlineData("4x")]
    [InlineData("40x")]
    [InlineData("xx")]
    [InlineData("4XX")]
    [InlineData("4044")]
    [InlineData("a404")]
    [InlineData(" 404")]
    public void CheckStatusPatternRejects(string text)
    {
        Support.ThrowsWith<UsageException>($"bad status \"{text}\"; write 404 or 4xx", () => Filters.CheckStatusPattern(text));
    }

    [Fact]
    public void ListParsersSplitStatuses()
    {
        Assert.Equal(["404", "5xx"], Filters.ParseStatusList("404,5xx"));
        Assert.Throws<UsageException>(() => Filters.ParseStatusList("404,abc"));
    }

    [Fact]
    public void ListParsersUpcaseMethods()
    {
        Assert.Equal(["GET", "POST"], Filters.ParseMethodList("get,Post"));
    }

    [Fact]
    public void ListParsersLowercaseHosts()
    {
        Assert.Equal(["a.example", "10.0.0.1"], Filters.ParseHostList("A.example,10.0.0.1"));
    }

    [Fact]
    public void ParseMinSecondsReadsANonNegativeNumber()
    {
        Assert.Equal(0.0, Filters.ParseMinSeconds("0"));
        Assert.Equal(1.5, Filters.ParseMinSeconds("1.5"));
    }

    [Theory]
    [InlineData("")]
    [InlineData("  ")]
    [InlineData("-1")]
    [InlineData("x")]
    [InlineData("Infinity")]
    [InlineData("NaN")]
    public void ParseMinSecondsRejects(string text)
    {
        Support.ThrowsWith<UsageException>(
            $"--slower-than must be a number of seconds, not \"{text}\"",
            () => Filters.ParseMinSeconds(text));
    }

    [Fact]
    public void MatchesStatusMatchesEverythingWhenThereAreNoPatterns()
    {
        Assert.True(Filters.MatchesStatus(404, []));
    }

    [Fact]
    public void MatchesStatusMatchesACodeExactly()
    {
        Assert.True(Filters.MatchesStatus(404, ["404"]));
        Assert.False(Filters.MatchesStatus(405, ["404"]));
        Assert.True(Filters.MatchesStatus(404, ["200", "404"]));
    }

    [Fact]
    public void MatchesStatusMatchesAClassByItsFirstDigit()
    {
        Assert.True(Filters.MatchesStatus(503, ["5xx"]));
        Assert.False(Filters.MatchesStatus(403, ["5xx"]));
        Assert.True(Filters.MatchesStatus(200, ["5xx", "2xx"]));
    }

    [Fact]
    public void MatchesMethodMatchesAMethod()
    {
        Assert.True(Filters.MatchesMethod("GET", []));
        Assert.True(Filters.MatchesMethod("GET", ["GET"]));
        Assert.False(Filters.MatchesMethod("GET", ["POST"]));
    }

    [Fact]
    public void MatchesHostMatchesAHost()
    {
        Assert.True(Filters.MatchesHost("a", []));
        Assert.True(Filters.MatchesHost("a", ["a", "b"]));
        Assert.False(Filters.MatchesHost("c", ["a", "b"]));
    }

    [Fact]
    public void MatchesPathMatchesAPathPrefix()
    {
        Assert.True(Filters.MatchesPath("/api/x", ""));
        Assert.True(Filters.MatchesPath("/api/x", "/api"));
        Assert.False(Filters.MatchesPath("/x/api", "/api"));
    }

    [Fact]
    public void MatchesSpeedMatchesASpeedEndsIncluded()
    {
        Assert.True(Filters.MatchesSpeed(1, 1));
        Assert.False(Filters.MatchesSpeed(0.9, 1));
        Assert.True(Filters.MatchesSpeed(2, 1));
    }

    [Fact]
    public void MatchesAgentDropsBotsOnlyWhenAsked()
    {
        Assert.True(Filters.MatchesAgent("Googlebot", false));
        Assert.False(Filters.MatchesAgent("Googlebot", true));
        Assert.True(Filters.MatchesAgent("Chrome/1", true));
    }

    private static readonly LogEntry E = Support.Entry();

    [Fact]
    public void MatchesRangeMatchesWithNoBounds()
    {
        Assert.True(Filters.MatchesRange(E, MakeFilters()));
    }

    [Fact]
    public void MatchesRangeIncludesTheSinceBoundAndExcludesTheUntilBound()
    {
        Assert.True(Filters.MatchesRange(E, MakeFilters() with { Since = Support.Stamp() }));
        Assert.False(Filters.MatchesRange(E, MakeFilters() with { Since = Support.Stamp() with { Second = 37 } }));
        Assert.False(Filters.MatchesRange(E, MakeFilters() with { Until = Support.Stamp() }));
        Assert.True(Filters.MatchesRange(E, MakeFilters() with { Until = Support.Stamp() with { Second = 37 } }));
    }

    [Fact]
    public void MatchesRangeChecksBothBoundsTogether()
    {
        Assert.True(Filters.MatchesRange(E, MakeFilters() with { Since = Support.Stamp() with { Hour = 13 }, Until = Support.Stamp() with { Hour = 14 } }));
        Assert.False(Filters.MatchesRange(E, MakeFilters() with { Since = Support.Stamp() with { Hour = 10 }, Until = Support.Stamp() with { Hour = 11 } }));
    }

    [Fact]
    public void BuildFiltersCopiesTheOptionsAndLeavesEmptyTimesAsNull()
    {
        Support.DeepEqual(
            new FilterSet(["GET"], ["5xx"], ["h"], "/a", 2, true, null, null),
            Filters.BuildFilters(Support.Options() with { Methods = ["GET"], Statuses = ["5xx"], Hosts = ["h"], PathPrefix = "/a", MinSeconds = 2, NoBots = true }));
    }

    [Fact]
    public void BuildFiltersParsesTheTimes()
    {
        var built = Filters.BuildFilters(Support.Options() with { Since = "2025-10-10", Until = "2025-10-11T01:02:03" });
        Assert.Equal(Support.Stamp() with { Hour = 0, Minute = 0, Second = 0 }, built.Since);
        Assert.Equal(Support.Stamp() with { Day = 11, Hour = 1, Minute = 2, Second = 3 }, built.Until);
    }

    [Fact]
    public void BuildFiltersRejectsABadTime()
    {
        Assert.Throws<UsageException>(() => Filters.BuildFilters(Support.Options() with { Since = "soon" }));
        Assert.Throws<UsageException>(() => Filters.BuildFilters(Support.Options() with { Until = "soon" }));
    }

    [Fact]
    public void MatchesRequiresEveryFilterToMatch()
    {
        var e = Support.Entry() with { Method = "GET", Status = 500, Host = "h", Path = "/api/x", Seconds = 2, Agent = "Chrome/1" };
        var all = MakeFilters() with
        {
            Methods = ["GET"],
            Statuses = ["5xx"],
            Hosts = ["h"],
            PathPrefix = "/api",
            MinSeconds = 1,
            NoBots = true,
            Since = Support.Stamp() with { Hour = 0 },
        };
        Assert.True(Filters.Matches(e, all));
        Assert.False(Filters.Matches(e, all with { Methods = ["POST"] }));
        Assert.False(Filters.Matches(e, all with { Statuses = ["4xx"] }));
        Assert.False(Filters.Matches(e, all with { Hosts = ["x"] }));
        Assert.False(Filters.Matches(e, all with { PathPrefix = "/x" }));
        Assert.False(Filters.Matches(e, all with { MinSeconds = 3 }));
        Assert.False(Filters.Matches(e with { Agent = "bot" }, all));
        Assert.False(Filters.Matches(e, all with { Since = Support.Stamp() with { Hour = 14 } }));
    }

    [Fact]
    public void ApplyFiltersKeepsTheMatchingEntriesInOrder()
    {
        var entries = new List<LogEntry>
        {
            Support.Entry() with { LineNumber = 1, Status = 200 },
            Support.Entry() with { LineNumber = 2, Status = 500 },
            Support.Entry() with { LineNumber = 3, Status = 502 },
        };
        Assert.Equal([2, 3], Filters.ApplyFilters(entries, MakeFilters() with { Statuses = ["5xx"] }).Select(e => e.LineNumber));
    }
}
