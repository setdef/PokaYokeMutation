namespace Logsum;

public static class Sessions
{
    public const int SessionGapSeconds = 1800;

    public static int ByHostThenTime(LogEntry a, LogEntry b)
    {
        if (a.Host != b.Host)
        {
            return string.Compare(a.Host, b.Host, StringComparison.InvariantCulture);
        }
        var gap = Timestamp.ToEpochSeconds(a.Timestamp) - Timestamp.ToEpochSeconds(b.Timestamp);
        return gap != 0 ? gap.CompareTo(0) : a.LineNumber - b.LineNumber;
    }

    public static bool StartsNewSession(LogEntry? previous, LogEntry entry)
    {
        if (previous is null || previous.Host != entry.Host)
        {
            return true;
        }
        var gap = Timestamp.ToEpochSeconds(entry.Timestamp) - Timestamp.ToEpochSeconds(previous.Timestamp);
        return gap > SessionGapSeconds;
    }

    public static Session OpenSession(LogEntry entry)
    {
        var start = Timestamp.ToEpochSeconds(entry.Timestamp);
        return new Session { Host = entry.Host, Requests = 1, First = entry.Timestamp, Start = start, End = start };
    }

    public static void ExtendSession(Session session, LogEntry entry)
    {
        session.Requests += 1;
        session.End = Timestamp.ToEpochSeconds(entry.Timestamp);
    }

    public static List<Session> FindSessions(IReadOnlyList<LogEntry> entries)
    {
        var sessions = new List<Session>();
        LogEntry? previous = null;
        foreach (var entry in Stats.StableSort(entries, ByHostThenTime))
        {
            if (StartsNewSession(previous, entry))
            {
                sessions.Add(OpenSession(entry));
            }
            else
            {
                ExtendSession(sessions[^1], entry);
            }
            previous = entry;
        }
        return sessions;
    }

    public static int LongestFirst(Session a, Session b)
    {
        var lengthA = a.End - a.Start;
        var lengthB = b.End - b.Start;
        if (lengthA != lengthB)
        {
            return lengthB.CompareTo(lengthA);
        }
        if (a.Requests != b.Requests)
        {
            return b.Requests - a.Requests;
        }
        return string.Compare(a.Host, b.Host, StringComparison.InvariantCulture);
    }
}
