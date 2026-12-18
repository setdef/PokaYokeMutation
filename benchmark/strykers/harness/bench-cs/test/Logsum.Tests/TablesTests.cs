namespace Logsum.Tests;

public class TablesTests
{
    private static readonly KeyCount[] Counts = [new("a", 6), new("b", 3), new("c", 1)];

    [Fact]
    public void CountTableListsKeysCountsSharesAndAChart()
    {
        Support.DeepEqual(
            new Table(
                "path",
                "Requests by path",
                ["key", "requests", "share", "chart"],
                [
                    ["a", "6", "60.0%", "####################"],
                    ["b", "3", "30.0%", "##########"],
                    ["c", "1", "10.0%", "###"],
                ]),
            Tables.CountTable("path", Counts, 10, 10, 1));
    }

    [Fact]
    public void CountTableShowsOnlyTheFirstRowsUpToTheLimit()
    {
        Assert.Equal(["a", "b"], Tables.CountTable("path", Counts, 10, 2, 1).Rows.Select(r => r[0]));
    }

    [Fact]
    public void CountTableHidesRowsBelowTheMinimumCountBeforeTheLimit()
    {
        Assert.Equal(["a", "b"], Tables.CountTable("path", Counts, 10, 5, 3).Rows.Select(r => r[0]));
        Assert.Equal(["a"], Tables.CountTable("path", Counts, 10, 1, 3).Rows.Select(r => r[0]));
    }

    [Fact]
    public void CountTableScalesTheChartToTheRowsShown()
    {
        Assert.Equal("###", Tables.CountTable("path", Counts, 10, 5, 1).Rows[2][3]);
        Assert.Equal(new string('#', 20), Tables.CountTable("path", [new KeyCount("x", 1)], 1, 5, 1).Rows[0][3]);
    }

    [Fact]
    public void CountTableHandlesNoRows()
    {
        Assert.Empty(Tables.CountTable("path", [], 0, 5, 1).Rows);
    }

    [Fact]
    public void StatusTableAddsTheTextOfEachStatus()
    {
        var table = Tables.StatusTable([new KeyCount("404", 1), new KeyCount("418", 1)], 2, 5, 1);
        Assert.Equal("status", table.Name);
        Assert.Equal(["404 Not Found", "418"], table.Rows.Select(r => r[0]));
    }

    [Fact]
    public void RequestTextJoinsMethodAndPath()
    {
        Assert.Equal("POST /x", Tables.RequestText(Support.Entry() with { Method = "POST", Path = "/x" }));
    }

    private static readonly LogEntry[] SlowEntries =
    [
        Support.Entry() with { LineNumber = 4, Seconds = 2.5, Bytes = 2048, Status = 500, Method = "POST", Path = "/x" },
    ];

    [Fact]
    public void SlowTableListsTheSlowRequests()
    {
        Support.DeepEqual(
            new Table("slow", "Slowest requests", ["line", "time", "request", "status"], [["4", "2.50 s", "POST /x", "500"]]),
            Tables.SlowTable(SlowEntries));
    }

    [Fact]
    public void LargeTableListsTheLargeResponses()
    {
        Support.DeepEqual(
            new Table("large", "Largest responses", ["line", "size", "request", "status"], [["4", "2.0 KiB", "POST /x", "500"]]),
            Tables.LargeTable(SlowEntries));
    }

    [Fact]
    public void LatencyTableListsEachStatistic()
    {
        var table = Tables.LatencyTable(Support.Latency() with { Min = 0.001, Mean = 0.1, P50 = 0.2, P90 = 0.5, P99 = 1, Max = 2 });
        Assert.Equal("latency", table.Name);
        Assert.Equal("Response time", table.Title);
        Assert.Equal(["statistic", "time"], table.Headers);
        Assert.Equal(
            [
                ["min", "1 ms"],
                ["mean", "100 ms"],
                ["p50", "200 ms"],
                ["p90", "500 ms"],
                ["p99", "1.00 s"],
                ["max", "2.00 s"],
            ],
            table.Rows);
    }

    [Fact]
    public void ErrorTableListsTheFirstProblemsUpToTheLimit()
    {
        var errors = new[] { new LineError(3, "one"), new LineError(5, "two") };
        Support.DeepEqual(
            new Table("errors", "Lines that did not parse", ["line", "problem"], [["3", "one"]]),
            Tables.ErrorTable(errors, 1));
        Assert.Equal(2, Tables.ErrorTable(errors, 5).Rows.Count);
    }

    [Fact]
    public void BandwidthTableShowsBytesAndTheirShareOfTheTotal()
    {
        Support.DeepEqual(
            new Table("bandwidth", "Bytes sent by path", ["key", "bytes", "share"], [["/a", "1.5 KiB", "75.0%"]]),
            Tables.BandwidthTable([new KeyCount("/a", 1536), new KeyCount("/b", 512)], 2048, 1));
    }

    [Fact]
    public void RateTableShowsRequestsFailuresAndTheFailureRate()
    {
        Support.DeepEqual(
            new Table("errorrate", "Server errors by time", ["key", "requests", "failures", "rate"], [["k", "4", "1", "25.0%"]]),
            Tables.RateTable([new Rate("k", 4, 1), new Rate("l", 1, 0)], 1));
    }

    [Fact]
    public void TimingTableShowsTheMeanAndMaximumTime()
    {
        Support.DeepEqual(
            new Table("avgtime", "Slowest paths on average", ["key", "requests", "mean", "max"], [["/a", "2", "500 ms", "1.00 s"]]),
            Tables.TimingTable([new Timing("/a", 2, 0.5, 1), new Timing("/b", 1, 0, 0)], 1));
    }

    [Fact]
    public void SessionTableShowsHostRequestsStartAndLength()
    {
        var sessions = new[] { new Session { Host = "h", Requests = 3, First = Support.Stamp(), Start = 100, End = 3761 } };
        Support.DeepEqual(
            new Table("session", "Longest sessions", ["host", "requests", "started", "length"], [["h", "3", "2025-10-10 13:55", "1h 01m 01s"]]),
            Tables.SessionTable(sessions));
    }

    private static readonly Summary Full = Support.Summary() with
    {
        Total = 4,
        Bytes = 100,
        Statuses = [new KeyCount("200", 4)],
        Classes = [new KeyCount("2xx", 4)],
        Methods = [new KeyCount("GET", 4)],
        Paths = [new KeyCount("/p", 4)],
        Hosts = [new KeyCount("h", 4)],
        Agents = [new KeyCount("Chrome", 4)],
        Systems = [new KeyCount("Linux", 4)],
        Buckets = [new KeyCount("b", 4)],
        Weekdays = [new KeyCount("Fri", 4)],
        Kinds = [new KeyCount("page", 4)],
        Referers = [new KeyCount("direct", 4)],
        Bandwidth = [new KeyCount("/p", 100)],
        Peaks = [new KeyCount("m", 4)],
        Rates = [new Rate("r", 4, 0)],
        Sessions = [new Session { Host = "h", Requests = 4, First = Support.Stamp(), Start = 0, End = 0 }],
        Timings = [new Timing("/p", 4, 1, 1)],
        Latency = Support.Latency() with { Count = 4 },
        Slowest = [Support.Entry()],
        Largest = [Support.Entry()],
        Errors = [new LineError(1, "m")],
    };

    [Fact]
    public void BuildTableBuildsATableForEverySectionFromTheRightData()
    {
        string? FirstCell(string name) => Tables.BuildTable(name, Full, 5, 1).Rows[0][0];
        Assert.Equal("200 OK", FirstCell("status"));
        Assert.Equal("2xx", FirstCell("class"));
        Assert.Equal("GET", FirstCell("method"));
        Assert.Equal("/p", FirstCell("path"));
        Assert.Equal("h", FirstCell("host"));
        Assert.Equal("Chrome", FirstCell("agent"));
        Assert.Equal("Linux", FirstCell("os"));
        Assert.Equal("b", FirstCell("hour"));
        Assert.Equal("Fri", FirstCell("weekday"));
        Assert.Equal("page", FirstCell("type"));
        Assert.Equal("direct", FirstCell("referer"));
        Assert.Equal("/p", FirstCell("bandwidth"));
        Assert.Equal("m", FirstCell("peak"));
        Assert.Equal("r", FirstCell("errorrate"));
        Assert.Equal("h", FirstCell("session"));
        Assert.Equal("/p", FirstCell("avgtime"));
        Assert.Equal("min", FirstCell("latency"));
        Assert.Equal("1", FirstCell("slow"));
        Assert.Equal("1", FirstCell("large"));
        Assert.Equal("1", FirstCell("errors"));
    }

    [Fact]
    public void BuildTableNamesEachTableAfterItsSectionAndGivesItATitle()
    {
        foreach (var name in Options.Sections)
        {
            var table = Tables.BuildTable(name, Full, 5, 1);
            Assert.Equal(name, table.Name);
            Assert.Equal(Tables.Titles[name], table.Title);
        }
    }

    [Fact]
    public void BuildTableBuildsTablesInTheOrderAsked()
    {
        Assert.Equal(["errors", "status"], Tables.BuildTables(["errors", "status"], Full, 5, 1).Select(t => t.Name));
        Assert.Empty(Tables.BuildTables([], Full, 5, 1));
    }

    [Fact]
    public void BuildTablePassesTheLimitAndMinimumOn()
    {
        var wide = Support.Summary() with { Total = 3, Paths = [new KeyCount("a", 2), new KeyCount("b", 1)] };
        Assert.Single(Tables.BuildTables(["path"], wide, 1, 1)[0].Rows);
        Assert.Single(Tables.BuildTables(["path"], wide, 5, 2)[0].Rows);
    }
}
