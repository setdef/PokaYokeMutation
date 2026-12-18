using System.Globalization;

namespace Logsum;

public static class Tables
{
    public static readonly Dictionary<string, string> Titles = new()
    {
        ["status"] = "Requests by status",
        ["class"] = "Requests by status class",
        ["method"] = "Requests by method",
        ["path"] = "Requests by path",
        ["host"] = "Requests by host",
        ["agent"] = "Requests by user agent",
        ["os"] = "Requests by operating system",
        ["weekday"] = "Requests by day of the week",
        ["avgtime"] = "Slowest paths on average",
        ["hour"] = "Requests by time",
        ["latency"] = "Response time",
        ["slow"] = "Slowest requests",
        ["large"] = "Largest responses",
        ["errors"] = "Lines that did not parse",
        ["type"] = "Requests by kind of file",
        ["referer"] = "Requests by referer",
        ["bandwidth"] = "Bytes sent by path",
        ["peak"] = "Busiest minutes",
        ["errorrate"] = "Server errors by time",
        ["session"] = "Longest sessions",
    };

    public static Table CountTable(
        string name,
        IReadOnlyList<KeyCount> counts,
        long total,
        int limit,
        int minCount)
    {
        var shown = counts.Where(item => item.Count >= minCount).Take(limit).ToList();
        var most = shown.Select(item => item.Count).Prepend(0).Max();
        var rows = shown.Select(item => new[]
        {
            item.Key,
            item.Count.ToString(CultureInfo.InvariantCulture),
            Format.FormatPercent(item.Count, total),
            Format.Bar(item.Count, most, 20),
        }).ToList();
        return new Table(name, Titles[name], ["key", "requests", "share", "chart"], rows);
    }

    public static string RequestText(LogEntry entry)
    {
        return $"{entry.Method} {entry.Path}";
    }

    public static Table SlowTable(IReadOnlyList<LogEntry> entries)
    {
        var rows = entries.Select(entry => new[]
        {
            entry.LineNumber.ToString(CultureInfo.InvariantCulture),
            Format.FormatSeconds(entry.Seconds),
            RequestText(entry),
            entry.Status.ToString(CultureInfo.InvariantCulture),
        }).ToList();
        return new Table("slow", Titles["slow"], ["line", "time", "request", "status"], rows);
    }

    public static Table LargeTable(IReadOnlyList<LogEntry> entries)
    {
        var rows = entries.Select(entry => new[]
        {
            entry.LineNumber.ToString(CultureInfo.InvariantCulture),
            Format.FormatBytes(entry.Bytes),
            RequestText(entry),
            entry.Status.ToString(CultureInfo.InvariantCulture),
        }).ToList();
        return new Table("large", Titles["large"], ["line", "size", "request", "status"], rows);
    }

    public static Table LatencyTable(Latency latency)
    {
        var rows = new List<string[]>
        {
            new[] { "min", Format.FormatSeconds(latency.Min) },
            new[] { "mean", Format.FormatSeconds(latency.Mean) },
            new[] { "p50", Format.FormatSeconds(latency.P50) },
            new[] { "p90", Format.FormatSeconds(latency.P90) },
            new[] { "p99", Format.FormatSeconds(latency.P99) },
            new[] { "max", Format.FormatSeconds(latency.Max) },
        };
        return new Table("latency", Titles["latency"], ["statistic", "time"], rows);
    }

    public static Table ErrorTable(IReadOnlyList<LineError> errors, int limit)
    {
        var rows = errors.Take(limit).Select(error => new[] { error.LineNumber.ToString(CultureInfo.InvariantCulture), error.Message }).ToList();
        return new Table("errors", Titles["errors"], ["line", "problem"], rows);
    }

    public static Table BandwidthTable(IReadOnlyList<KeyCount> counts, long bytes, int limit)
    {
        var rows = counts
            .Take(limit)
            .Select(item => new[] { item.Key, Format.FormatBytes(item.Count), Format.FormatPercent(item.Count, bytes) })
            .ToList();
        return new Table("bandwidth", Titles["bandwidth"], ["key", "bytes", "share"], rows);
    }

    public static Table RateTable(IReadOnlyList<Rate> rates, int limit)
    {
        var rows = rates
            .Take(limit)
            .Select(rate => new[]
            {
                rate.Key,
                rate.Total.ToString(CultureInfo.InvariantCulture),
                rate.Failures.ToString(CultureInfo.InvariantCulture),
                Format.FormatPercent(rate.Failures, rate.Total),
            })
            .ToList();
        return new Table("errorrate", Titles["errorrate"], ["key", "requests", "failures", "rate"], rows);
    }

    public static Table SessionTable(IReadOnlyList<Session> sessions)
    {
        var rows = sessions.Select(session => new[]
        {
            session.Host,
            session.Requests.ToString(CultureInfo.InvariantCulture),
            Timestamp.BucketLabel(session.First, "minute"),
            Format.FormatDuration(session.End - session.Start),
        }).ToList();
        return new Table("session", Titles["session"], ["host", "requests", "started", "length"], rows);
    }

    public static Table StatusTable(IReadOnlyList<KeyCount> counts, long total, int limit, int minCount)
    {
        var table = CountTable("status", counts, total, limit, minCount);
        foreach (var row in table.Rows)
        {
            row[0] = StatusText.DescribeStatus(row[0]);
        }
        return table;
    }

    public static Table TimingTable(IReadOnlyList<Timing> timings, int limit)
    {
        var rows = timings
            .Take(limit)
            .Select(timing => new[]
            {
                timing.Key,
                timing.Requests.ToString(CultureInfo.InvariantCulture),
                Format.FormatSeconds(timing.Mean),
                Format.FormatSeconds(timing.Max),
            })
            .ToList();
        return new Table("avgtime", Titles["avgtime"], ["key", "requests", "mean", "max"], rows);
    }

    public static Table BuildTable(string name, Summary summary, int limit, int minCount)
    {
        switch (name)
        {
            case "status":
                return StatusTable(summary.Statuses, summary.Total, limit, minCount);
            case "class":
                return CountTable(name, summary.Classes, summary.Total, limit, minCount);
            case "method":
                return CountTable(name, summary.Methods, summary.Total, limit, minCount);
            case "path":
                return CountTable(name, summary.Paths, summary.Total, limit, minCount);
            case "host":
                return CountTable(name, summary.Hosts, summary.Total, limit, minCount);
            case "agent":
                return CountTable(name, summary.Agents, summary.Total, limit, minCount);
            case "hour":
                return CountTable(name, summary.Buckets, summary.Total, limit, minCount);
            case "os":
                return CountTable(name, summary.Systems, summary.Total, limit, minCount);
            case "weekday":
                return CountTable(name, summary.Weekdays, summary.Total, limit, minCount);
            case "avgtime":
                return TimingTable(summary.Timings, limit);
            case "latency":
                return LatencyTable(summary.Latency);
            case "slow":
                return SlowTable(summary.Slowest);
            case "large":
                return LargeTable(summary.Largest);
            case "type":
                return CountTable(name, summary.Kinds, summary.Total, limit, minCount);
            case "referer":
                return CountTable(name, summary.Referers, summary.Total, limit, minCount);
            case "bandwidth":
                return BandwidthTable(summary.Bandwidth, summary.Bytes, limit);
            case "peak":
                return CountTable(name, summary.Peaks, summary.Total, limit, minCount);
            case "session":
                return SessionTable(summary.Sessions);
            case "errorrate":
                return RateTable(summary.Rates, limit);
            default:
                return ErrorTable(summary.Errors, limit);
        }
    }

    public static List<Table> BuildTables(IReadOnlyList<string> sections, Summary summary, int limit, int minCount)
    {
        return sections.Select(name => BuildTable(name, summary, limit, minCount)).ToList();
    }
}
