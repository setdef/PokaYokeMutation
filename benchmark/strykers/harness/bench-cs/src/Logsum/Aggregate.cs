namespace Logsum;

public static class Aggregate
{
    public static List<KeyCount> CountBy(IEnumerable<LogEntry> entries, Func<LogEntry, string> keyOf)
    {
        return entries.GroupBy(keyOf).Select(group => new KeyCount(group.Key, group.Count())).ToList();
    }

    public static int ByCountThenKey(KeyCount a, KeyCount b)
    {
        if (a.Count != b.Count)
        {
            return b.Count.CompareTo(a.Count);
        }
        return string.Compare(a.Key, b.Key, StringComparison.InvariantCulture);
    }

    public static int ByKey(KeyCount a, KeyCount b)
    {
        return string.Compare(a.Key, b.Key, StringComparison.InvariantCulture);
    }

    public static int BySlowest(LogEntry a, LogEntry b)
    {
        if (a.Seconds != b.Seconds)
        {
            return b.Seconds.CompareTo(a.Seconds);
        }
        return a.LineNumber - b.LineNumber;
    }

    public static int ByLargest(LogEntry a, LogEntry b)
    {
        if (a.Bytes != b.Bytes)
        {
            return b.Bytes.CompareTo(a.Bytes);
        }
        return a.LineNumber - b.LineNumber;
    }

    public static List<LogEntry> TopEntries(IReadOnlyList<LogEntry> entries, Comparison<LogEntry> compare, int limit)
    {
        return Stats.StableSort(entries, compare).Take(limit).ToList();
    }

    public static string StatusClass(LogEntry entry)
    {
        return $"{entry.Status / 100}xx";
    }

    public static bool IsFailure(LogEntry entry)
    {
        return entry.Status >= 500;
    }

    public static List<KeyCount> SumBy(IEnumerable<LogEntry> entries, Func<LogEntry, string> keyOf)
    {
        return entries.GroupBy(keyOf).Select(group => new KeyCount(group.Key, group.Sum(entry => entry.Bytes))).ToList();
    }

    public static List<Rate> RateBy(IEnumerable<LogEntry> entries, Func<LogEntry, string> keyOf)
    {
        var rates = entries
            .GroupBy(keyOf)
            .Select(group => new Rate(group.Key, group.Count(), group.Count(IsFailure)));
        return Stats.StableSort(rates, (a, b) => string.Compare(a.Key, b.Key, StringComparison.InvariantCulture));
    }

    public static List<Timing> TimingBy(IEnumerable<LogEntry> entries, Func<LogEntry, string> keyOf)
    {
        var timings = entries.GroupBy(keyOf).Select(group =>
        {
            var seconds = group.Select(entry => entry.Seconds).ToList();
            return new Timing(group.Key, seconds.Count, Stats.Mean(seconds), seconds.Max());
        });
        return Stats.StableSort(timings, (a, b) => a.Mean != b.Mean ? b.Mean.CompareTo(a.Mean) : string.Compare(a.Key, b.Key, StringComparison.InvariantCulture));
    }

    public static string MinuteLabel(LogEntry entry)
    {
        return Timestamp.BucketLabel(entry.Timestamp, "minute");
    }

    public static string PathOf(LogEntry entry, bool normalize, int depth)
    {
        var path = normalize ? Paths.NormalizePath(entry.Path) : entry.Path;
        return Paths.LimitDepth(path, depth);
    }

    public static Summary Summarize(
        IReadOnlyList<LogEntry> entries,
        IReadOnlyList<LineError> errors,
        int limit,
        string bucket,
        bool normalize,
        int depth)
    {
        return new Summary(
            Total: entries.Count,
            Bytes: Stats.Sum(entries.Select(entry => entry.Bytes)),
            Statuses: Stats.StableSort(CountBy(entries, entry => entry.Status.ToString()), ByKey),
            Classes: Stats.StableSort(CountBy(entries, StatusClass), ByKey),
            Methods: Stats.StableSort(CountBy(entries, entry => entry.Method), ByCountThenKey),
            Paths: Stats.StableSort(CountBy(entries, entry => PathOf(entry, normalize, depth)), ByCountThenKey),
            Systems: Stats.StableSort(CountBy(entries, entry => Agent.OsFamily(entry.Agent)), ByCountThenKey),
            Hosts: Stats.StableSort(CountBy(entries, entry => entry.Host), ByCountThenKey),
            Agents: Stats.StableSort(CountBy(entries, entry => Agent.AgentFamily(entry.Agent)), ByCountThenKey),
            Buckets: Stats.StableSort(CountBy(entries, entry => Timestamp.BucketLabel(entry.Timestamp, bucket)), ByKey),
            Weekdays: Stats.StableSort(CountBy(entries, entry => Timestamp.WeekdayName(entry.Timestamp)), ByCountThenKey),
            Kinds: Stats.StableSort(CountBy(entries, entry => Paths.KindOf(entry.Path)), ByCountThenKey),
            Referers: Stats.StableSort(CountBy(entries, entry => Paths.RefererHost(entry.Referer)), ByCountThenKey),
            Bandwidth: Stats.StableSort(SumBy(entries, entry => PathOf(entry, normalize, depth)), ByCountThenKey),
            Peaks: Stats.StableSort(CountBy(entries, MinuteLabel), ByCountThenKey),
            Rates: RateBy(entries, entry => Timestamp.BucketLabel(entry.Timestamp, bucket)),
            Timings: TimingBy(entries, entry => PathOf(entry, normalize, depth)),
            Sessions: Stats.StableSort(Sessions.FindSessions(entries), Sessions.LongestFirst).Take(limit).ToList(),
            Latency: Stats.LatencyOf(entries.Select(entry => entry.Seconds).ToList()),
            Slowest: TopEntries(entries, BySlowest, limit),
            Largest: TopEntries(entries, ByLargest, limit),
            Errors: errors);
    }
}
