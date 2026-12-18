namespace Logsum.Tests;

public class ParserTests
{
    [Fact]
    public void IsIpv4RecognizesFourDottedNumbers()
    {
        Assert.True(Parser.IsIpv4("10.0.0.1"));
        Assert.False(Parser.IsIpv4("10.0.0"));
        Assert.False(Parser.IsIpv4("example.com"));
    }

    [Fact]
    public void ParseHostReturnsAnIpv4AddressUnchanged()
    {
        Assert.Equal("203.0.113.5", Parser.ParseHost("203.0.113.5"));
        Assert.Equal("255.255.255.255", Parser.ParseHost("255.255.255.255"));
    }

    [Theory]
    [InlineData("256.0.0.1")]
    [InlineData("1.256.0.1")]
    [InlineData("1.1.256.1")]
    [InlineData("1.1.1.256")]
    public void ParseHostRejectsTheAddress(string text)
    {
        Support.ThrowsWith<LogParseException>($"bad address \"{text}\"", () => Parser.ParseHost(text));
    }

    [Fact]
    public void ParseHostLowercasesAHostName()
    {
        Assert.Equal("web-1.example.com", Parser.ParseHost("Web-1.Example.COM"));
        Assert.Equal("a", Parser.ParseHost("a"));
    }

    [Theory]
    [InlineData("-bad")]
    [InlineData("bad-")]
    [InlineData("ba_d")]
    [InlineData("ba d")]
    [InlineData(".x")]
    [InlineData("x.")]
    public void ParseHostRejectsTheHost(string text)
    {
        Support.ThrowsWith<LogParseException>($"bad host \"{text}\"", () => Parser.ParseHost(text));
    }

    [Fact]
    public void DashToEmptyTurnsALoneDashIntoAnEmptyString()
    {
        Assert.Equal("", Parser.DashToEmpty("-"));
        Assert.Equal("alice", Parser.DashToEmpty("alice"));
        Assert.Equal("--", Parser.DashToEmpty("--"));
    }

    [Fact]
    public void ParseStatusAccepts100Through599()
    {
        Assert.Equal(100, Parser.ParseStatus("100"));
        Assert.Equal(404, Parser.ParseStatus("404"));
        Assert.Equal(599, Parser.ParseStatus("599"));
    }

    [Fact]
    public void ParseStatusRejects099And600()
    {
        Support.ThrowsWith<LogParseException>("status 99 is outside 100 to 599", () => Parser.ParseStatus("099"));
        Support.ThrowsWith<LogParseException>("status 600 is outside 100 to 599", () => Parser.ParseStatus("600"));
    }

    [Fact]
    public void ParseBytesReadsACountAndTreatsADashAsZero()
    {
        Assert.Equal(2326, Parser.ParseBytes("2326"));
        Assert.Equal(0, Parser.ParseBytes("0"));
        Assert.Equal(0, Parser.ParseBytes("-"));
    }

    [Fact]
    public void StripQueryCutsThePathAtTheQuestionMark()
    {
        Assert.Equal("/a", Parser.StripQuery("/a?b=1"));
        Assert.Equal("/a", Parser.StripQuery("/a"));
        Assert.Equal("/", Parser.StripQuery("/?x"));
    }

    [Fact]
    public void ParseRequestSplitsMethodPathAndProtocol()
    {
        Assert.Equal(("GET", "/a/b", "HTTP/1.1"), Parser.ParseRequest("GET /a/b?c=1 HTTP/1.1"));
        Assert.Equal(("OPTIONS", "*", "HTTP/2"), Parser.ParseRequest("OPTIONS * HTTP/2"));
    }

    [Fact]
    public void ParseRequestAcceptsEveryKnownMethod()
    {
        foreach (var method in Parser.Methods)
        {
            Assert.Equal(method, Parser.ParseRequest($"{method} / HTTP/1.0").Method);
        }
    }

    [Fact]
    public void ParseRequestRejectsTextThatIsNotARequest()
    {
        Support.ThrowsWith<LogParseException>("bad request \"-\"", () => Parser.ParseRequest("-"));
        Assert.Throws<LogParseException>(() => Parser.ParseRequest("get / HTTP/1.1"));
        Assert.Throws<LogParseException>(() => Parser.ParseRequest("GET / HTTP/1.1 extra"));
    }

    [Fact]
    public void ParseRequestRejectsAnUnknownMethod()
    {
        Support.ThrowsWith<LogParseException>("unknown method \"BREW\"", () => Parser.ParseRequest("BREW / HTTP/1.1"));
    }

    [Fact]
    public void ParseRequestRejectsAPathThatDoesNotStartWithASlash()
    {
        Support.ThrowsWith<LogParseException>("bad path \"index.html\"", () => Parser.ParseRequest("GET index.html HTTP/1.1"));
    }

    [Fact]
    public void ParseLineParsesAWholeLine()
    {
        Assert.Equal(
            new LogEntry(
                7,
                "203.0.113.5",
                "alice",
                Support.Stamp(),
                "GET",
                "/index.html",
                "HTTP/1.1",
                200,
                2326,
                "https://Example.com/start",
                "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
                0.123),
            Parser.ParseLine(Support.LogLine(), 7));
    }

    [Fact]
    public void ParseLineTurnsDashesIntoEmptyFields()
    {
        var parsed = Parser.ParseLine(Support.LogLine(new Support.LineParts { User = "-", Bytes = "-", Referer = "-", Agent = "-" }), 1);
        Assert.Equal("", parsed.User);
        Assert.Equal(0, parsed.Bytes);
        Assert.Equal("", parsed.Referer);
        Assert.Equal("", parsed.Agent);
    }

    [Fact]
    public void ParseLineReadsAWholeNumberOfSeconds()
    {
        Assert.Equal(2.0, Parser.ParseLine(Support.LogLine(new Support.LineParts { Seconds = "2" }), 1).Seconds);
    }

    [Fact]
    public void ParseLineRejectsALineInAnotherFormat()
    {
        Support.ThrowsWith<LogParseException>("line does not match the access-log format", () => Parser.ParseLine("hello", 1));
        Assert.Throws<LogParseException>(() => Parser.ParseLine(Support.LogLine(new Support.LineParts { Seconds = "fast" }), 1));
        Assert.Throws<LogParseException>(() => Parser.ParseLine(Support.LogLine(new Support.LineParts { Status = "20" }), 1));
        Assert.Throws<LogParseException>(() => Parser.ParseLine(Support.LogLine() + " extra", 1));
    }

    [Fact]
    public void ParseLinePassesOnTheErrorOfAField()
    {
        Support.ThrowsIncluding<LogParseException>("bad address \"300.1.1.1\"", () => Parser.ParseLine(Support.LogLine(new Support.LineParts { Host = "300.1.1.1" }), 1));
        Support.ThrowsIncluding<LogParseException>("unknown month", () => Parser.ParseLine(Support.LogLine(new Support.LineParts { Time = "10/Foo/2025:13:55:36 +0000" }), 1));
        Support.ThrowsIncluding<LogParseException>("unknown method", () => Parser.ParseLine(Support.LogLine(new Support.LineParts { Request = "BREW / HTTP/1.1" }), 1));
        Support.ThrowsIncluding<LogParseException>("status 999", () => Parser.ParseLine(Support.LogLine(new Support.LineParts { Status = "999" }), 1));
    }

    [Fact]
    public void IsBlankFindsBlankLines()
    {
        Assert.True(Parser.IsBlank(""));
        Assert.True(Parser.IsBlank("  \t"));
        Assert.False(Parser.IsBlank(" x "));
    }

    [Fact]
    public void IsCommentFindsCommentLines()
    {
        Assert.True(Parser.IsComment("# note"));
        Assert.False(Parser.IsComment(" # note"));
    }

    [Fact]
    public void ParseLinesCollectsEntriesAndErrorsNumberingLinesFrom1()
    {
        var result = Parser.ParseLines([Support.LogLine(), "", "# comment", "garbage", Support.LogLine(new Support.LineParts { Status = "404" })]);
        Assert.Equal([(1, 200), (5, 404)], result.Entries.Select(e => (e.LineNumber, e.Status)));
        Assert.Equal([new LineError(4, "line does not match the access-log format")], result.Errors);
    }

    [Fact]
    public void ParseLinesPassesOnAnErrorThatIsNotAParseError()
    {
        Support.ThrowsIncluding<InvalidOperationException>("boom", () => Parser.ParseLines([Support.LogLine()], (_, _) => throw new InvalidOperationException("boom")));
    }

    [Fact]
    public void ParseLinesReturnsNothingForNoLines()
    {
        var result = Parser.ParseLines([]);
        Assert.Empty(result.Entries);
        Assert.Empty(result.Errors);
    }
}
