namespace Logsum.Tests;

public class OptionsTests
{
    [Fact]
    public void NeedValueReturnsAValueAndRejectsAMissingOne()
    {
        Assert.Equal("5", Options.NeedValue("--top", "5"));
        Support.ThrowsWith<UsageException>("--top needs a value", () => Options.NeedValue("--top", null));
    }

    [Fact]
    public void ParseWholeNumberAcceptsAWholeNumberAtOrAboveTheLeast()
    {
        Assert.Equal(0, Options.ParseWholeNumber("--depth", "0", 0));
        Assert.Equal(7, Options.ParseWholeNumber("--depth", "7", 0));
        Assert.Equal(1, Options.ParseWholeNumber("--top", "1", 1));
    }

    [Theory]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("x")]
    [InlineData("1.5")]
    [InlineData("-1")]
    [InlineData("0")]
    [InlineData("Infinity")]
    public void ParseWholeNumberRejectsWhenAtLeast1IsNeeded(string text)
    {
        Support.ThrowsWith<UsageException>(
            $"--top must be a whole number of at least 1, not \"{text}\"",
            () => Options.ParseWholeNumber("--top", text, 1));
    }

    [Fact]
    public void ParseWholeNumberRejectsANegativeNumberWhen0IsTheLeast()
    {
        Support.ThrowsIncluding<UsageException>("at least 0", () => Options.ParseWholeNumber("--depth", "-1", 0));
    }

    [Fact]
    public void ParseTopReadsACountOfRows()
    {
        Assert.Equal(25, Options.ParseTop("25"));
        Support.ThrowsIncluding<UsageException>("--top must be", () => Options.ParseTop("0"));
    }

    [Fact]
    public void ParseSectionsReadsAListOfKnownSections()
    {
        Assert.Equal(["status", "slow"], Options.ParseSections("status,slow"));
    }

    [Fact]
    public void ParseSectionsRejectsAnUnknownSection()
    {
        Support.ThrowsWith<UsageException>(
            $"unknown section \"nope\"; choose from {string.Join(", ", Options.Sections)}",
            () => Options.ParseSections("status,nope"));
        Assert.Throws<UsageException>(() => Options.ParseSections(""));
    }

    [Fact]
    public void ParseSectionsKnowsEverySection()
    {
        Assert.Equal(
            [
                "status", "class", "method", "path", "host", "agent", "hour", "latency", "slow", "large", "errors",
                "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
            ],
            Options.Sections);
    }

    [Fact]
    public void ParseChoiceAcceptsAChoiceAndRejectsAnother()
    {
        Assert.Equal("json", Options.ParseChoice("--format", "json", Options.Formats));
        Support.ThrowsWith<UsageException>(
            "--format must be one of text, json, csv, markdown, not \"xml\"",
            () => Options.ParseChoice("--format", "xml", Options.Formats));
    }

    [Fact]
    public void DefaultOptionsPrintsEverythingTenRowsAsTextByTheHour()
    {
        Support.DeepEqual(
            new Settings
            {
                File = "",
                Sections = Options.Sections,
                Top = 10,
                Help = false,
                Format = "text",
                Bucket = "hour",
                Methods = [],
                Statuses = [],
                Hosts = [],
                PathPrefix = "",
                MinSeconds = 0,
                Normalize = false,
                NoBots = false,
                Depth = 0,
                MinCount = 1,
                Since = "",
                Until = "",
            },
            Options.DefaultOptions());
        Assert.Equal(10, Options.DefaultTop);
    }

    private static Settings Apply(string name, string value)
    {
        var options = Options.DefaultOptions();
        Options.ApplyValueOption(options, name, value);
        return options;
    }

    [Theory]
    [InlineData("--top", "3", "Top", 3)]
    [InlineData("-n", "3", "Top", 3)]
    [InlineData("--sections", "path,host", "Sections", new[] { "path", "host" })]
    [InlineData("-s", "path", "Sections", new[] { "path" })]
    [InlineData("--format", "csv", "Format", "csv")]
    [InlineData("-f", "json", "Format", "json")]
    [InlineData("--bucket", "day", "Bucket", "day")]
    [InlineData("-b", "minute", "Bucket", "minute")]
    [InlineData("--method", "get,post", "Methods", new[] { "GET", "POST" })]
    [InlineData("--status", "404,5xx", "Statuses", new[] { "404", "5xx" })]
    [InlineData("--host", "A.example", "Hosts", new[] { "a.example" })]
    [InlineData("--slower-than", "1.5", "MinSeconds", 1.5)]
    [InlineData("--depth", "2", "Depth", 2)]
    [InlineData("--min-count", "4", "MinCount", 4)]
    [InlineData("--path-prefix", "/api", "PathPrefix", "/api")]
    [InlineData("--since", "2025-01-01", "Since", "2025-01-01")]
    [InlineData("--until", "2025-02-01", "Until", "2025-02-01")]
    public void ApplyValueOptionApplies(string name, string value, string property, object expected)
    {
        var actual = typeof(Settings).GetProperty(property)!.GetValue(Apply(name, value));
        Assert.Equal(expected, actual);
    }

    [Fact]
    public void ApplyValueOptionRejectsAnUnknownName()
    {
        Support.ThrowsWith<UsageException>("unknown option \"--nope\"", () => Options.ApplyValueOption(Options.DefaultOptions(), "--nope", "1"));
    }

    [Fact]
    public void ApplyValueOptionListsEveryOptionThatTakesAValue()
    {
        foreach (var name in Options.ValueOptions)
        {
            var error = Record.Exception(() => Options.ApplyValueOption(Options.DefaultOptions(), name, "1"));
            Assert.DoesNotContain("unknown option", error?.Message ?? "");
        }
        Assert.Equal(17, Options.ValueOptions.Length);
    }

    [Fact]
    public void ApplyArgumentSetsAFlagAndUsesOneArgument()
    {
        var options = Options.DefaultOptions();
        Assert.Equal(1, Options.ApplyArgument(options, ["--help"], 0));
        Assert.True(options.Help);
        Assert.Equal(1, Options.ApplyArgument(options, ["-h"], 0));
        Assert.Equal(1, Options.ApplyArgument(options, ["--no-bots"], 0));
        Assert.True(options.NoBots);
        Assert.Equal(1, Options.ApplyArgument(options, ["--normalize"], 0));
        Assert.True(options.Normalize);
    }

    [Fact]
    public void ApplyArgumentTakesAValueAndUsesTwoArguments()
    {
        var options = Options.DefaultOptions();
        Assert.Equal(2, Options.ApplyArgument(options, ["x", "--top", "4"], 1));
        Assert.Equal(4, options.Top);
    }

    [Fact]
    public void ApplyArgumentRejectsAnOptionWithNoValue()
    {
        Support.ThrowsWith<UsageException>("--top needs a value", () => Options.ApplyArgument(Options.DefaultOptions(), ["--top"], 0));
    }

    [Fact]
    public void ApplyArgumentTakesTheFileName()
    {
        var options = Options.DefaultOptions();
        Assert.Equal(1, Options.ApplyArgument(options, ["a.log"], 0));
        Assert.Equal("a.log", options.File);
    }

    [Fact]
    public void ApplyArgumentRejectsASecondFileAndAnUnknownOption()
    {
        var options = Options.DefaultOptions() with { File = "a.log" };
        Support.ThrowsWith<UsageException>("only one file may be given", () => Options.ApplyArgument(options, ["b.log"], 0));
        Support.ThrowsWith<UsageException>("unknown option \"-x\"", () => Options.ApplyArgument(Options.DefaultOptions(), ["-x"], 0));
    }

    [Fact]
    public void ParseOptionsReadsAFileNameAlone()
    {
        Support.DeepEqual(Options.DefaultOptions() with { File = "a.log" }, Options.ParseOptions(["a.log"]));
    }

    [Fact]
    public void ParseOptionsReadsOptionsBeforeAndAfterTheFileName()
    {
        var options = Options.ParseOptions(["-n", "3", "a.log", "--format", "json", "--no-bots"]);
        Assert.Equal("a.log", options.File);
        Assert.Equal(3, options.Top);
        Assert.Equal("json", options.Format);
        Assert.True(options.NoBots);
    }

    [Fact]
    public void ParseOptionsLetsTheHelpFlagStandAlone()
    {
        Assert.True(Options.ParseOptions(["--help"]).Help);
    }

    [Fact]
    public void ParseOptionsRejectsAMissingFileName()
    {
        Support.ThrowsWith<UsageException>("no file given", () => Options.ParseOptions([]));
        Support.ThrowsWith<UsageException>("no file given", () => Options.ParseOptions(["-n", "3"]));
    }

    [Fact]
    public void ParseOptionsPassesOnTheErrorOfAnOption()
    {
        Assert.Throws<UsageException>(() => Options.ParseOptions(["a.log", "--top", "x"]));
        Support.ThrowsIncluding<UsageException>("unknown option \"--bogus\"", () => Options.ParseOptions(["a.log", "--bogus"]));
    }

    [Fact]
    public void UsageDescribesEveryOption()
    {
        var text = Options.Usage();
        Assert.StartsWith("Usage: logsum [options] FILE\n\nOptions:\n", text);
        foreach (var flag in new[]
        {
            "--sections", "--top", "--format", "--bucket", "--method", "--status", "--host",
            "--slower-than", "--depth", "--min-count", "--no-bots", "--normalize", "--path-prefix",
            "--since", "--until", "--help",
        })
        {
            Assert.Contains(flag, text);
        }
        Assert.Contains(string.Join(", ", Options.Sections), text);
        Assert.Contains("(default: 10)", text);
    }
}
