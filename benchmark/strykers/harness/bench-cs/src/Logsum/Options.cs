using System.Globalization;

namespace Logsum;

public static class Options
{
    public static readonly string[] Sections =
    [
        "status", "class", "method", "path", "host", "agent", "hour",
        "latency", "slow", "large", "errors", "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
    ];

    public static readonly string[] Formats = ["text", "json", "csv", "markdown"];

    public const int DefaultTop = 10;

    public static string NeedValue(string name, string? value)
    {
        if (value is null)
        {
            throw new UsageException($"{name} needs a value");
        }
        return value;
    }

    public static int ParseWholeNumber(string name, string text, int least)
    {
        if (text.Trim() == ""
            || !double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out var number)
            || !double.IsInteger(number)
            || number < least)
        {
            throw new UsageException($"{name} must be a whole number of at least {least}, not \"{text}\"");
        }
        return (int)number;
    }

    public static int ParseTop(string text)
    {
        return ParseWholeNumber("--top", text, 1);
    }

    public static string[] ParseSections(string text)
    {
        var names = text.Split(',');
        foreach (var name in names)
        {
            if (!Sections.Contains(name))
            {
                throw new UsageException($"unknown section \"{name}\"; choose from {string.Join(", ", Sections)}");
            }
        }
        return names;
    }

    public static string ParseChoice(string name, string text, IReadOnlyList<string> choices)
    {
        if (!choices.Contains(text))
        {
            throw new UsageException($"{name} must be one of {string.Join(", ", choices)}, not \"{text}\"");
        }
        return text;
    }

    public static Settings DefaultOptions()
    {
        return new Settings
        {
            File = "",
            Sections = Sections,
            Top = DefaultTop,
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
        };
    }

    public static readonly string[] ValueOptions =
    [
        "--top", "-n", "--sections", "-s", "--format", "-f", "--bucket", "-b",
        "--method", "--status", "--host", "--slower-than", "--depth", "--min-count", "--path-prefix", "--since", "--until",
    ];

    public static void ApplyValueOption(Settings options, string name, string value)
    {
        switch (name)
        {
            case "--top":
            case "-n":
                options.Top = ParseTop(value);
                break;
            case "--sections":
            case "-s":
                options.Sections = ParseSections(value);
                break;
            case "--format":
            case "-f":
                options.Format = ParseChoice("--format", value, Formats);
                break;
            case "--bucket":
            case "-b":
                options.Bucket = ParseChoice("--bucket", value, Timestamp.Buckets);
                break;
            case "--method":
                options.Methods = Filters.ParseMethodList(value);
                break;
            case "--status":
                options.Statuses = Filters.ParseStatusList(value);
                break;
            case "--host":
                options.Hosts = Filters.ParseHostList(value);
                break;
            case "--slower-than":
                options.MinSeconds = Filters.ParseMinSeconds(value);
                break;
            case "--depth":
                options.Depth = ParseWholeNumber("--depth", value, 0);
                break;
            case "--min-count":
                options.MinCount = ParseWholeNumber("--min-count", value, 1);
                break;
            case "--path-prefix":
                options.PathPrefix = value;
                break;
            case "--since":
                options.Since = value;
                break;
            case "--until":
                options.Until = value;
                break;
            default:
                throw new UsageException($"unknown option \"{name}\"");
        }
    }

    public static int ApplyArgument(Settings options, IReadOnlyList<string> argv, int index)
    {
        var argument = argv[index];
        if (argument == "--help" || argument == "-h")
        {
            options.Help = true;
            return 1;
        }
        if (argument == "--no-bots")
        {
            options.NoBots = true;
            return 1;
        }
        if (argument == "--normalize")
        {
            options.Normalize = true;
            return 1;
        }
        if (ValueOptions.Contains(argument))
        {
            ApplyValueOption(options, argument, NeedValue(argument, argv.ElementAtOrDefault(index + 1)));
            return 2;
        }
        if (argument.StartsWith('-'))
        {
            throw new UsageException($"unknown option \"{argument}\"");
        }
        if (options.File != "")
        {
            throw new UsageException("only one file may be given");
        }
        options.File = argument;
        return 1;
    }

    public static Settings ParseOptions(IReadOnlyList<string> argv)
    {
        var options = DefaultOptions();
        var index = 0;
        while (index < argv.Count)
        {
            index += ApplyArgument(options, argv, index);
        }
        if (!options.Help && options.File == "")
        {
            throw new UsageException("no file given");
        }
        return options;
    }

    public static string Usage()
    {
        return string.Join("\n", [
            "Usage: logsum [options] FILE",
            "",
            "Options:",
            $"  -s, --sections LIST   sections to print: {string.Join(", ", Sections)} (default: all)",
            $"  -n, --top N           rows per section (default: {DefaultTop})",
            $"  -f, --format NAME     {string.Join(", ", Formats)} (default: text)",
            $"  -b, --bucket NAME     time bucket for the hour section: {string.Join(", ", Timestamp.Buckets)} (default: hour)",
            "      --method LIST     keep only these methods, such as GET,POST",
            "      --status LIST     keep only these statuses, such as 404 or 5xx",
            "      --host LIST       keep only these hosts",
            "      --slower-than S   keep only requests that took at least S seconds",
            "      --depth N         group paths by their first N segments (default: 0, all)",
            "      --min-count N     hide rows with fewer than N requests (default: 1)",
            "      --no-bots         drop requests from crawlers and spiders",
            "      --normalize       group paths such as /users/42 as /users/:id",
            "      --path-prefix P   keep only paths that start with P",
            "      --since TIME      keep requests at or after TIME (YYYY-MM-DD[THH:MM[:SS]])",
            "      --until TIME      keep requests before TIME",
            "  -h, --help            print this help",
        ]);
    }
}
