using System.Text;

namespace Logsum;

public sealed record Streams(Func<string, string> ReadFile, Action<string> Out, Action<string> Err);

public static class Cli
{
    public static List<string> SplitLines(string text)
    {
        var lines = text.Split('\n').ToList();
        if (lines[^1] == "")
        {
            lines.RemoveAt(lines.Count - 1);
        }
        return lines.Select(line => line.EndsWith('\r') ? line[..^1] : line).ToList();
    }

    public static bool IsFileError(object? error)
    {
        return error is IOException or UnauthorizedAccessException;
    }

    public static Summary SummaryOf(string text, Settings options)
    {
        var parsed = Parser.ParseLines(SplitLines(text));
        var entries = Filters.ApplyFilters(parsed.Entries, Filters.BuildFilters(options));
        return Aggregate.Summarize(entries, parsed.Errors, options.Top, options.Bucket, options.Normalize, options.Depth);
    }

    public static int Run(IReadOnlyList<string> argv, Streams streams)
    {
        try
        {
            var options = Options.ParseOptions(argv);
            if (options.Help)
            {
                streams.Out(Options.Usage() + "\n");
                return 0;
            }
            var summary = SummaryOf(streams.ReadFile(options.File), options);
            var tables = Tables.BuildTables(options.Sections, summary, options.Top, options.MinCount);
            streams.Out(Renderer.Render(options.Format, summary, tables));
            return summary.Errors.Count == 0 ? 0 : 1;
        }
        catch (UsageException error)
        {
            streams.Err($"logsum: {error.Message}\n{Options.Usage()}\n");
            return 2;
        }
        catch (Exception error) when (IsFileError(error))
        {
            streams.Err($"logsum: cannot read file: {error.Message}\n");
            return 2;
        }
    }

    public static Streams RealStreams()
    {
        return new Streams(
            path => Encoding.UTF8.GetString(File.ReadAllBytes(path)),
            text => Console.Out.Write(text),
            text => Console.Error.Write(text));
    }
}
