namespace Logsum;

public sealed record Stamp(int Year, int Month, int Day, int Hour, int Minute, int Second);

public sealed record LogEntry(
    int LineNumber,
    string Host,
    string User,
    Stamp Timestamp,
    string Method,
    string Path,
    string Protocol,
    int Status,
    long Bytes,
    string Referer,
    string Agent,
    double Seconds);

public sealed record LineError(int LineNumber, string Message);

public sealed record FilterSet(
    IReadOnlyList<string> Methods,
    IReadOnlyList<string> Statuses,
    IReadOnlyList<string> Hosts,
    string PathPrefix,
    double MinSeconds,
    bool NoBots,
    Stamp? Since,
    Stamp? Until);

public sealed record Settings
{
    public required string File { get; set; }
    public required IReadOnlyList<string> Sections { get; set; }
    public required int Top { get; set; }
    public required bool Help { get; set; }
    public required string Format { get; set; }
    public required string Bucket { get; set; }
    public required IReadOnlyList<string> Methods { get; set; }
    public required IReadOnlyList<string> Statuses { get; set; }
    public required IReadOnlyList<string> Hosts { get; set; }
    public required string PathPrefix { get; set; }
    public required double MinSeconds { get; set; }
    public required bool Normalize { get; set; }
    public required bool NoBots { get; set; }
    public required int Depth { get; set; }
    public required int MinCount { get; set; }
    public required string Since { get; set; }
    public required string Until { get; set; }
}

public sealed record KeyCount(string Key, long Count);

public sealed record Rate(string Key, int Total, int Failures);

public sealed record Timing(string Key, int Requests, double Mean, double Max);

public sealed record Session
{
    public required string Host { get; init; }
    public required int Requests { get; set; }
    public required Stamp First { get; init; }
    public required long Start { get; init; }
    public required long End { get; set; }
}

public sealed record Latency(int Count, double Min, double Mean, double P50, double P90, double P99, double Max);

public sealed record Summary(
    int Total,
    long Bytes,
    IReadOnlyList<KeyCount> Statuses,
    IReadOnlyList<KeyCount> Classes,
    IReadOnlyList<KeyCount> Methods,
    IReadOnlyList<KeyCount> Paths,
    IReadOnlyList<KeyCount> Hosts,
    IReadOnlyList<KeyCount> Agents,
    IReadOnlyList<KeyCount> Systems,
    IReadOnlyList<KeyCount> Buckets,
    IReadOnlyList<KeyCount> Kinds,
    IReadOnlyList<KeyCount> Weekdays,
    IReadOnlyList<KeyCount> Referers,
    IReadOnlyList<KeyCount> Bandwidth,
    IReadOnlyList<KeyCount> Peaks,
    IReadOnlyList<Rate> Rates,
    IReadOnlyList<Session> Sessions,
    IReadOnlyList<Timing> Timings,
    Latency Latency,
    IReadOnlyList<LogEntry> Slowest,
    IReadOnlyList<LogEntry> Largest,
    IReadOnlyList<LineError> Errors);

public sealed record Table(string Name, string Title, IReadOnlyList<string> Headers, IReadOnlyList<string[]> Rows);
