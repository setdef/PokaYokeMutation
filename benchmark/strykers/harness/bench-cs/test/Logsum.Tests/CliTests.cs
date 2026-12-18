using System.Runtime.CompilerServices;
using System.Text.Json.Nodes;

namespace Logsum.Tests;

public class CliTests
{
    private sealed class Fake
    {
        public required Streams Streams { get; init; }
        public required List<string> Out { get; init; }
        public required List<string> Err { get; init; }
        public required List<string> Read { get; init; }
    }

    private static Fake MakeFake(Dictionary<string, string> files)
    {
        var output = new List<string>();
        var errors = new List<string>();
        var read = new List<string>();
        var streams = new Streams(
            path =>
            {
                read.Add(path);
                if (!files.TryGetValue(path, out var text))
                {
                    throw new FileNotFoundException($"ENOENT: no such file, open '{path}'");
                }
                return text;
            },
            output.Add,
            errors.Add);
        return new Fake { Streams = streams, Out = output, Err = errors, Read = read };
    }

    private static readonly string Log = string.Join("\n", [
        Support.LogLine(new Support.LineParts { Request = "GET /a HTTP/1.1", Status = "200", Seconds = "0.5" }),
        Support.LogLine(new Support.LineParts { Request = "GET /b HTTP/1.1", Status = "500", Seconds = "2" }),
        Support.LogLine(new Support.LineParts { Request = "POST /a HTTP/1.1", Status = "404", Seconds = "1" }),
    ]) + "\n";

    private static string SupportPath([CallerFilePath] string path = "")
    {
        return Path.Combine(Path.GetDirectoryName(path)!, "Support.cs");
    }

    [Fact]
    public void SplitLinesSplitsOnNewlinesAndDropsTheLastEmptyPiece()
    {
        Assert.Equal(["a", "b"], Cli.SplitLines("a\nb\n"));
        Assert.Equal(["a", "b"], Cli.SplitLines("a\nb"));
        Assert.Empty(Cli.SplitLines(""));
    }

    [Fact]
    public void SplitLinesKeepsBlankLinesInTheMiddleAndStripsCarriageReturns()
    {
        Assert.Equal(["a", "", "b"], Cli.SplitLines("a\r\n\r\nb\r\n"));
        Assert.Equal(["a\rb"], Cli.SplitLines("a\rb"));
    }

    [Fact]
    public void IsFileErrorIsTrueForAnErrorWithACode()
    {
        Assert.True(Cli.IsFileError(new UnauthorizedAccessException("x")));
        Assert.False(Cli.IsFileError(new Exception("x")));
        Assert.False(Cli.IsFileError("x"));
        Assert.False(Cli.IsFileError(new { code = "x" }));
    }

    [Fact]
    public void SummaryOfParsesFiltersAndSummarizes()
    {
        var result = Cli.SummaryOf(Log, Support.Options() with { Statuses = ["5xx", "4xx"], Top = 1 });
        Assert.Equal(2, result.Total);
        Assert.Single(result.Slowest);
    }

    [Fact]
    public void SummaryOfKeepsTheLinesThatDidNotParse()
    {
        var result = Cli.SummaryOf(Log + "garbage\n", Support.Options());
        Assert.Equal([new LineError(4, "line does not match the access-log format")], result.Errors);
    }

    [Fact]
    public void SummaryOfBucketsNormalizesAndLimitsDepthAsAsked()
    {
        var result = Cli.SummaryOf(Log, Support.Options() with { Bucket = "month", Normalize = true, Depth = 1 });
        Assert.Equal([new KeyCount("2025-10", 3)], result.Buckets);
        Assert.Equal([new KeyCount("/a", 2), new KeyCount("/b", 1)], result.Paths);
    }

    [Fact]
    public void RunPrintsHelpAndExits0WithoutReadingAFile()
    {
        var f = MakeFake(new());
        Assert.Equal(0, Cli.Run(["--help"], f.Streams));
        Assert.Equal([Options.Usage() + "\n"], f.Out);
        Assert.Empty(f.Read);
        Assert.Empty(f.Err);
    }

    [Fact]
    public void RunPrintsATextReportAndExits0()
    {
        var f = MakeFake(new() { ["a.log"] = Log });
        Assert.Equal(0, Cli.Run(["--sections", "status,slow", "--top", "2", "a.log"], f.Streams));
        Assert.Equal(["a.log"], f.Read);
        Assert.Empty(f.Err);
        Assert.Single(f.Out);
        Assert.Equal(
            string.Join("\n", [
                "Requests: 3",
                "Bytes sent: 6.8 KiB",
                "Unparsed lines: 0",
                "",
                "Requests by status",
                "------------------",
                "key            requests  share                 chart",
                "200 OK                1  33.3%  ####################",
                "404 Not Found         1  33.3%  ####################",
                "",
                "Slowest requests",
                "----------------",
                "line    time  request  status",
                "2     2.00 s   GET /b     500",
                "3     1.00 s  POST /a     404",
                "",
            ]),
            f.Out[0]);
    }

    [Fact]
    public void RunPrintsJsonAndCsvAndMarkdown()
    {
        var json = MakeFake(new() { ["a.log"] = Log });
        Assert.Equal(0, Cli.Run(["-f", "json", "-s", "method", "a.log"], json.Streams));
        Assert.True(JsonNode.DeepEquals(
            JsonNode.Parse("""
                [
                  { "key": "GET", "requests": "2", "share": "66.7%", "chart": "####################" },
                  { "key": "POST", "requests": "1", "share": "33.3%", "chart": "##########" }
                ]
                """),
            JsonNode.Parse(json.Out[0])!["sections"]!["method"]));
        var csv = MakeFake(new() { ["a.log"] = Log });
        Assert.Equal(0, Cli.Run(["-f", "csv", "-s", "class", "a.log"], csv.Streams));
        Assert.Contains("class,2xx,1,33.3%", csv.Out[0]);
        var markdown = MakeFake(new() { ["a.log"] = Log });
        Assert.Equal(0, Cli.Run(["-f", "markdown", "-s", "class", "a.log"], markdown.Streams));
        Assert.Contains("## Requests by status class", markdown.Out[0]);
    }

    [Fact]
    public void RunExits1WhenSomeLinesDidNotParseAndStillPrintsTheReport()
    {
        var f = MakeFake(new() { ["a.log"] = Log + "garbage\n" });
        Assert.Equal(1, Cli.Run(["-s", "errors", "a.log"], f.Streams));
        Assert.Contains("Unparsed lines: 1", f.Out[0]);
        Assert.Matches("4 +line does not match the access-log format", f.Out[0]);
        Assert.Empty(f.Err);
    }

    [Fact]
    public void RunExits2WithTheUsageOnAUsageError()
    {
        var f = MakeFake(new());
        Assert.Equal(2, Cli.Run(["--top"], f.Streams));
        Assert.Empty(f.Out);
        Assert.Equal([$"logsum: --top needs a value\n{Options.Usage()}\n"], f.Err);
    }

    [Fact]
    public void RunExits2OnABadTime()
    {
        var f = MakeFake(new() { ["a.log"] = Log });
        Assert.Equal(2, Cli.Run(["--since", "soon", "a.log"], f.Streams));
        Assert.Contains("bad time \"soon\"", f.Err[0]);
    }

    [Fact]
    public void RunExits2WhenTheFileCannotBeRead()
    {
        var f = MakeFake(new());
        Assert.Equal(2, Cli.Run(["missing.log"], f.Streams));
        Assert.Equal(["logsum: cannot read file: ENOENT: no such file, open 'missing.log'\n"], f.Err);
    }

    [Fact]
    public void RunPassesOnAnyOtherError()
    {
        var streams = MakeFake(new()).Streams with { ReadFile = _ => throw new InvalidOperationException("boom") };
        Support.ThrowsWith<InvalidOperationException>("boom", () => Cli.Run(["a.log"], streams));
    }

    [Fact]
    public void RealStreamsReadsFilesAndWritesToTheProcessStreams()
    {
        var streams = Cli.RealStreams();
        var originalOut = Console.Out;
        var originalErr = Console.Error;
        var stdout = new StringWriter();
        var stderr = new StringWriter();
        Console.SetOut(stdout);
        Console.SetError(stderr);
        try
        {
            streams.Out("to out");
            streams.Err("to err");
        }
        finally
        {
            Console.SetOut(originalOut);
            Console.SetError(originalErr);
        }
        Assert.Equal("to out", stdout.ToString());
        Assert.Equal("to err", stderr.ToString());
        Assert.Contains("public static string LogLine", streams.ReadFile(SupportPath()));
        Assert.ThrowsAny<IOException>(() => streams.ReadFile("/no/such/file"));
    }
}
