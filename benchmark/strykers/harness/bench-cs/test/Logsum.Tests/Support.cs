using System.Text.Json;

namespace Logsum.Tests;

public static class Support
{
    public static Stamp Stamp()
    {
        return new Stamp(2025, 10, 10, 13, 55, 36);
    }

    public static LogEntry Entry()
    {
        return new LogEntry(1, "203.0.113.5", "", Stamp(), "GET", "/index.html", "HTTP/1.1", 200, 1000, "", "", 0.1);
    }

    public sealed record LineParts
    {
        public string Host { get; init; } = "203.0.113.5";
        public string Ident { get; init; } = "-";
        public string User { get; init; } = "alice";
        public string Time { get; init; } = "10/Oct/2025:13:55:36 +0000";
        public string Request { get; init; } = "GET /index.html?x=1 HTTP/1.1";
        public string Status { get; init; } = "200";
        public string Bytes { get; init; } = "2326";
        public string Referer { get; init; } = "https://Example.com/start";
        public string Agent { get; init; } = "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36";
        public string Seconds { get; init; } = "0.123";
    }

    public static string LogLine(LineParts? overrides = null)
    {
        var parts = overrides ?? new LineParts();
        return $"{parts.Host} {parts.Ident} {parts.User} [{parts.Time}] \"{parts.Request}\" {parts.Status} {parts.Bytes} \"{parts.Referer}\" \"{parts.Agent}\" {parts.Seconds}";
    }

    public static Settings Options()
    {
        return Logsum.Options.DefaultOptions() with { File = "access.log" };
    }

    public static Latency Latency()
    {
        return new Latency(0, 0, 0, 0, 0, 0, 0);
    }

    public static Summary Summary()
    {
        return new Summary(0, 0, [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], Latency(), [], [], []);
    }

    public static void DeepEqual<T>(T expected, T actual)
    {
        Assert.Equal(JsonSerializer.Serialize(expected), JsonSerializer.Serialize(actual));
    }

    public static void ThrowsWith<T>(string message, Action action) where T : Exception
    {
        var error = Assert.Throws<T>(action);
        Assert.Equal(message, error.Message);
    }

    public static void ThrowsIncluding<T>(string text, Action action) where T : Exception
    {
        var error = Assert.Throws<T>(action);
        Assert.Contains(text, error.Message);
    }
}
