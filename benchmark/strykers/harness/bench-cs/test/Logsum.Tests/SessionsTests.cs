namespace Logsum.Tests;

public class SessionsTests
{
    private static Session MakeSession(string host = "h", int requests = 1, long end = 0)
    {
        return new Session { Host = host, Requests = requests, First = Support.Stamp(), Start = 0, End = end };
    }

    [Fact]
    public void ByHostThenTimeSortsByHostThenTimeThenLine()
    {
        var a = Support.Entry() with { Host = "a", LineNumber = 5 };
        var b = Support.Entry() with { Host = "b", LineNumber = 1 };
        var early = Support.Entry() with { Host = "a", LineNumber = 9, Timestamp = Support.Stamp() with { Second = 0 } };
        var sameTime = Support.Entry() with { Host = "a", LineNumber = 6 };
        var sorted = new List<LogEntry> { b, a, early, sameTime };
        sorted.Sort(Sessions.ByHostThenTime);
        Assert.Equal([9, 5, 6, 1], sorted.Select(e => e.LineNumber));
    }

    [Fact]
    public void StartsNewSessionStartsOneWhenThereIsNoPreviousEntry()
    {
        var previous = Support.Entry() with { Host = "a" };
        Assert.True(Sessions.StartsNewSession(null, previous));
    }

    [Fact]
    public void StartsNewSessionStartsOneForAnotherHost()
    {
        var previous = Support.Entry() with { Host = "a" };
        Assert.True(Sessions.StartsNewSession(previous, Support.Entry() with { Host = "b" }));
    }

    [Fact]
    public void StartsNewSessionContinuesWithinTheGapEndsIncludedAndStartsOnePastIt()
    {
        var previous = Support.Entry() with { Host = "a" };
        Assert.Equal(1800, Sessions.SessionGapSeconds);
        LogEntry Later(int minute, int second) =>
            Support.Entry() with { Host = "a", Timestamp = Support.Stamp() with { Hour = 14, Minute = minute, Second = second } };
        Assert.False(Sessions.StartsNewSession(previous, Later(25, 36)));
        Assert.True(Sessions.StartsNewSession(previous, Later(25, 37)));
        Assert.False(Sessions.StartsNewSession(previous, Support.Entry() with { Host = "a" }));
    }

    [Fact]
    public void OpenSessionOpensASessionAtAnEntryAndExtendSessionExtendsIt()
    {
        var opened = Sessions.OpenSession(Support.Entry() with { Host = "a" });
        Assert.Equal(
            new Session { Host = "a", Requests = 1, First = Support.Stamp(), Start = 1760104536, End = 1760104536 },
            opened);
        Sessions.ExtendSession(opened, Support.Entry() with { Timestamp = Support.Stamp() with { Second = 46 } });
        Assert.Equal(2, opened.Requests);
        Assert.Equal(1760104546, opened.End);
    }

    [Fact]
    public void FindSessionsGroupsEachHostsRequestsIntoSessions()
    {
        var entries = new List<LogEntry>
        {
            Support.Entry() with { Host = "b", LineNumber = 1 },
            Support.Entry() with { Host = "a", LineNumber = 2, Timestamp = Support.Stamp() with { Hour = 10, Minute = 0 } },
            Support.Entry() with { Host = "a", LineNumber = 3, Timestamp = Support.Stamp() with { Hour = 10, Minute = 4 } },
            Support.Entry() with { Host = "a", LineNumber = 4, Timestamp = Support.Stamp() with { Hour = 14 } },
        };
        var sessions = Sessions.FindSessions(entries);
        Assert.Equal(
            [("a", 2, 240L), ("a", 1, 0L), ("b", 1, 0L)],
            sessions.Select(s => (s.Host, s.Requests, s.End - s.Start)));
    }

    [Fact]
    public void FindSessionsFindsNoneInNoEntries()
    {
        Assert.Empty(Sessions.FindSessions([]));
    }

    [Fact]
    public void LongestFirstSortsByLengthThenRequestsThenHost()
    {
        var sessions = new List<Session>
        {
            MakeSession("d", 1, 10),
            MakeSession("c", 5, 5),
            MakeSession("b", 2, 5),
            MakeSession("a", 2, 5),
        };
        sessions.Sort(Sessions.LongestFirst);
        Assert.Equal(["d", "c", "a", "b"], sessions.Select(s => s.Host));
    }
}
