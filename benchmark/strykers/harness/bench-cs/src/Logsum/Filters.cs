using System.Globalization;
using System.Text.RegularExpressions;

namespace Logsum;

public static class Filters
{
    private static readonly Regex StatusPattern = new Regex(
        @"^[1-5]([0-9]{2}|xx)\z",
        RegexOptions.CultureInvariant);

    public static string CheckStatusPattern(string pattern)
    {
        if (!StatusPattern.IsMatch(pattern))
        {
            throw new UsageException($"bad status \"{pattern}\"; write 404 or 4xx");
        }
        return pattern;
    }

    public static string[] ParseStatusList(string text)
    {
        return text.Split(',').Select(CheckStatusPattern).ToArray();
    }

    public static string[] ParseMethodList(string text)
    {
        return text.Split(',').Select(name => name.ToUpperInvariant()).ToArray();
    }

    public static string[] ParseHostList(string text)
    {
        return text.Split(',').Select(name => name.ToLowerInvariant()).ToArray();
    }

    public static double ParseMinSeconds(string text)
    {
        if (text.Trim() == ""
            || !double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out var seconds)
            || !double.IsFinite(seconds)
            || seconds < 0)
        {
            throw new UsageException($"--slower-than must be a number of seconds, not \"{text}\"");
        }
        return seconds;
    }

    public static bool MatchesStatus(int status, IReadOnlyList<string> patterns)
    {
        if (patterns.Count == 0)
        {
            return true;
        }
        var text = status.ToString(CultureInfo.InvariantCulture);
        return patterns.Any(pattern =>
        {
            if (pattern.EndsWith("xx", StringComparison.Ordinal))
            {
                return text[0] == pattern[0];
            }
            return text == pattern;
        });
    }

    public static bool MatchesMethod(string method, IReadOnlyList<string> methods)
    {
        return methods.Count == 0 || methods.Contains(method);
    }

    public static bool MatchesHost(string host, IReadOnlyList<string> hosts)
    {
        return hosts.Count == 0 || hosts.Contains(host);
    }

    public static bool MatchesSpeed(double seconds, double minSeconds)
    {
        return seconds >= minSeconds;
    }

    public static bool MatchesAgent(string agent, bool noBots)
    {
        return !noBots || Agent.AgentFamily(agent) != "bot";
    }

    public static bool MatchesPath(string path, string prefix)
    {
        return path.StartsWith(prefix, StringComparison.Ordinal);
    }

    public static bool MatchesRange(LogEntry entry, FilterSet filters)
    {
        if (filters.Since is not null && Timestamp.CompareTimestamps(entry.Timestamp, filters.Since) < 0)
        {
            return false;
        }
        if (filters.Until is not null && Timestamp.CompareTimestamps(entry.Timestamp, filters.Until) >= 0)
        {
            return false;
        }
        return true;
    }

    public static FilterSet BuildFilters(Settings options)
    {
        return new FilterSet(
            options.Methods,
            options.Statuses,
            options.Hosts,
            options.PathPrefix,
            options.MinSeconds,
            options.NoBots,
            options.Since == "" ? null : Timestamp.ParseBoundary(options.Since),
            options.Until == "" ? null : Timestamp.ParseBoundary(options.Until));
    }

    public static bool Matches(LogEntry entry, FilterSet filters)
    {
        return MatchesMethod(entry.Method, filters.Methods)
            && MatchesStatus(entry.Status, filters.Statuses)
            && MatchesHost(entry.Host, filters.Hosts)
            && MatchesPath(entry.Path, filters.PathPrefix)
            && MatchesSpeed(entry.Seconds, filters.MinSeconds)
            && MatchesAgent(entry.Agent, filters.NoBots)
            && MatchesRange(entry, filters);
    }

    public static List<LogEntry> ApplyFilters(IReadOnlyList<LogEntry> entries, FilterSet filters)
    {
        return entries.Where(entry => Matches(entry, filters)).ToList();
    }
}
