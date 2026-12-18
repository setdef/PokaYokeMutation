namespace Logsum.Tests;

public class AggregateTests
{
    [Fact]
    public void CountByCountsEntriesByKeyInOrderOfFirstAppearance()
    {
        var entries = new[]
        {
            Support.Entry() with { Path = "/b" },
            Support.Entry() with { Path = "/a" },
            Support.Entry() with { Path = "/b" },
        };
        Assert.Equal([new KeyCount("/b", 2), new KeyCount("/a", 1)], Aggregate.CountBy(entries, e => e.Path));
    }

    [Fact]
    public void CountByReturnsNothingForNoEntries()
    {
        Assert.Empty(Aggregate.CountBy([], e => e.Path));
    }

    [Fact]
    public void SortingSortsCountsByCountThenKey()
    {
        var counts = new List<KeyCount> { new("b", 1), new("a", 1), new("c", 3) };
        counts.Sort(Aggregate.ByCountThenKey);
        Assert.Equal(["c", "a", "b"], counts.Select(c => c.Key));
    }

    [Fact]
    public void SortingSortsCountsByKey()
    {
        Assert.True(Aggregate.ByKey(new KeyCount("a", 9), new KeyCount("b", 1)) < 0);
        Assert.True(Aggregate.ByKey(new KeyCount("b", 1), new KeyCount("a", 9)) > 0);
        Assert.Equal(0, Aggregate.ByKey(new KeyCount("a", 1), new KeyCount("a", 2)));
    }

    [Fact]
    public void SortingSortsEntriesBySecondsSlowestFirstThenByLine()
    {
        var a = Support.Entry() with { LineNumber = 1, Seconds = 1 };
        var b = Support.Entry() with { LineNumber = 2, Seconds = 2 };
        var c = Support.Entry() with { LineNumber = 3, Seconds = 2 };
        var sorted = new List<LogEntry> { a, c, b };
        sorted.Sort(Aggregate.BySlowest);
        Assert.Equal([2, 3, 1], sorted.Select(e => e.LineNumber));
    }

    [Fact]
    public void SortingSortsEntriesByBytesLargestFirstThenByLine()
    {
        var a = Support.Entry() with { LineNumber = 1, Bytes = 1 };
        var b = Support.Entry() with { LineNumber = 2, Bytes = 2 };
        var c = Support.Entry() with { LineNumber = 3, Bytes = 2 };
        var sorted = new List<LogEntry> { a, c, b };
        sorted.Sort(Aggregate.ByLargest);
        Assert.Equal([2, 3, 1], sorted.Select(e => e.LineNumber));
    }

    [Fact]
    public void TopEntriesReturnsALimitedSortedCopy()
    {
        var entries = new List<LogEntry>
        {
            Support.Entry() with { LineNumber = 1, Seconds = 1 },
            Support.Entry() with { LineNumber = 2, Seconds = 3 },
            Support.Entry() with { LineNumber = 3, Seconds = 2 },
        };
        Assert.Equal([2, 3], Aggregate.TopEntries(entries, Aggregate.BySlowest, 2).Select(e => e.LineNumber));
        Assert.Equal([1, 2, 3], entries.Select(e => e.LineNumber));
    }

    [Fact]
    public void SmallHelpersNameTheStatusClass()
    {
        Assert.Equal("4xx", Aggregate.StatusClass(Support.Entry() with { Status = 404 }));
        Assert.Equal("2xx", Aggregate.StatusClass(Support.Entry() with { Status = 200 }));
        Assert.Equal("5xx", Aggregate.StatusClass(Support.Entry() with { Status = 599 }));
    }

    [Fact]
    public void SmallHelpersCall500AndAboveAFailure()
    {
        Assert.True(Aggregate.IsFailure(Support.Entry() with { Status = 500 }));
        Assert.False(Aggregate.IsFailure(Support.Entry() with { Status = 499 }));
    }

    [Fact]
    public void SmallHelpersLabelTheMinute()
    {
        Assert.Equal("2025-10-10 13:55", Aggregate.MinuteLabel(Support.Entry()));
    }

    [Fact]
    public void SmallHelpersNormalizeAndLimitAPathOnRequest()
    {
        var e = Support.Entry() with { Path = "/users/42/edit" };
        Assert.Equal("/users/42/edit", Aggregate.PathOf(e, false, 0));
        Assert.Equal("/users/:id/edit", Aggregate.PathOf(e, true, 0));
        Assert.Equal("/users/*", Aggregate.PathOf(e, false, 1));
        Assert.Equal("/users/:id/*", Aggregate.PathOf(e, true, 2));
    }

    [Fact]
    public void SumByAddsBytesByKey()
    {
        var entries = new[]
        {
            Support.Entry() with { Path = "/a", Bytes = 5 },
            Support.Entry() with { Path = "/b", Bytes = 1 },
            Support.Entry() with { Path = "/a", Bytes = 7 },
        };
        Assert.Equal([new KeyCount("/a", 12), new KeyCount("/b", 1)], Aggregate.SumBy(entries, e => e.Path));
    }

    [Fact]
    public void RateByCountsRequestsAndServerErrorsByKeySortedByKey()
    {
        var entries = new[]
        {
            Support.Entry() with { Path = "/b", Status = 500 },
            Support.Entry() with { Path = "/a", Status = 200 },
            Support.Entry() with { Path = "/b", Status = 404 },
            Support.Entry() with { Path = "/b", Status = 503 },
        };
        Assert.Equal([new Rate("/a", 1, 0), new Rate("/b", 3, 2)], Aggregate.RateBy(entries, e => e.Path));
    }

    [Fact]
    public void TimingByGivesTheMeanAndMaximumSlowestMeanFirst()
    {
        var entries = new[]
        {
            Support.Entry() with { Path = "/a", Seconds = 1 },
            Support.Entry() with { Path = "/b", Seconds = 4 },
            Support.Entry() with { Path = "/a", Seconds = 3 },
            Support.Entry() with { Path = "/c", Seconds = 2 },
        };
        Assert.Equal(
            [new Timing("/b", 1, 4, 4), new Timing("/a", 2, 2, 3), new Timing("/c", 1, 2, 2)],
            Aggregate.TimingBy(entries, e => e.Path));
    }

    private static readonly LogEntry[] Entries =
    [
        Support.Entry() with { LineNumber = 1, Path = "/a", Status = 200, Bytes = 100, Seconds = 0.5, Method = "GET", Host = "h1", Agent = "Googlebot", Referer = "https://x.example/p", Timestamp = Support.Stamp() with { Hour = 9 } },
        Support.Entry() with { LineNumber = 2, Path = "/a", Status = 500, Bytes = 300, Seconds = 2, Method = "POST", Host = "h2", Agent = "Mozilla/5.0 (Windows NT 10.0) Chrome/1", Timestamp = Support.Stamp() with { Hour = 10 } },
        Support.Entry() with { LineNumber = 3, Path = "/u/7/x", Status = 404, Bytes = 50, Seconds = 1, Method = "GET", Host = "h1", Timestamp = Support.Stamp() with { Hour = 10 } },
    ];

    private static readonly LineError[] Errors = [new LineError(9, "bad")];

    [Fact]
    public void SummarizeSummarizesTheEntries()
    {
        var result = Aggregate.Summarize(Entries, Errors, 2, "hour", false, 0);
        Assert.Equal(3, result.Total);
        Assert.Equal(450, result.Bytes);
        Assert.Equal([new KeyCount("200", 1), new KeyCount("404", 1), new KeyCount("500", 1)], result.Statuses);
        Assert.Equal(["2xx", "4xx", "5xx"], result.Classes.Select(c => c.Key));
        Assert.Equal([new KeyCount("GET", 2), new KeyCount("POST", 1)], result.Methods);
        Assert.Equal([new KeyCount("/a", 2), new KeyCount("/u/7/x", 1)], result.Paths);
        Assert.Equal([new KeyCount("h1", 2), new KeyCount("h2", 1)], result.Hosts);
        Assert.Equal([new KeyCount("bot", 1), new KeyCount("Chrome", 1), new KeyCount("none", 1)], result.Agents);
        Assert.Equal([new KeyCount("unknown", 2), new KeyCount("Windows", 1)], result.Systems);
        Assert.Equal([new KeyCount("2025-10-10 09:00", 1), new KeyCount("2025-10-10 10:00", 2)], result.Buckets);
        Assert.Equal([new KeyCount("Fri", 3)], result.Weekdays);
        Assert.Equal([new KeyCount("other", 3)], result.Kinds);
        Assert.Equal([new KeyCount("direct", 2), new KeyCount("x.example", 1)], result.Referers);
        Assert.Equal([new KeyCount("/a", 400), new KeyCount("/u/7/x", 50)], result.Bandwidth);
        Assert.Equal([2L, 1L], result.Peaks.Select(p => p.Count));
        Assert.Equal([new Rate("2025-10-10 09:00", 1, 0), new Rate("2025-10-10 10:00", 2, 1)], result.Rates);
        Assert.Equal([("h1", 1), ("h1", 1)], result.Sessions.Select(s => (s.Host, s.Requests)));
        Assert.Equal(["/a", "/u/7/x"], result.Timings.Select(t => t.Key));
        Assert.Equal(3, result.Latency.Count);
        Assert.Equal([2, 3], result.Slowest.Select(e => e.LineNumber));
        Assert.Equal([2, 1], result.Largest.Select(e => e.LineNumber));
        Assert.Same(Errors, result.Errors);
    }

    [Fact]
    public void SummarizeNormalizesPathsLimitsTheirDepthAndBucketsByTheGivenUnit()
    {
        var result = Aggregate.Summarize(Entries, [], 5, "day", true, 2);
        Assert.Equal([new KeyCount("/a", 2), new KeyCount("/u/:id/*", 1)], result.Paths);
        Assert.Equal(["/a", "/u/:id/*"], result.Bandwidth.Select(b => b.Key));
        Assert.Equal(["/a", "/u/:id/*"], result.Timings.Select(t => t.Key));
        Assert.Equal([new KeyCount("2025-10-10", 3)], result.Buckets);
        Assert.Equal(["2025-10-10"], result.Rates.Select(r => r.Key));
    }

    [Fact]
    public void SummarizeSummarizesNothing()
    {
        var result = Aggregate.Summarize([], [], 5, "hour", false, 0);
        Assert.Equal(0, result.Total);
        Assert.Equal(0, result.Bytes);
        Assert.Equal(0, result.Latency.Count);
        Assert.Empty(result.Slowest);
    }
}
