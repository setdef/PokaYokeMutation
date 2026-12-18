using System.Globalization;
using System.Text.RegularExpressions;

namespace Logsum;

public static class Parser
{
    public static readonly string[] Methods =
    [
        "GET", "HEAD", "POST", "PUT", "DELETE", "PATCH", "OPTIONS", "CONNECT", "TRACE",
    ];

    private static readonly Regex LinePattern = new Regex(
        @"^(\S+) (\S+) (\S+) \[([^\]]+)\] ""([^""]*)"" ([0-9]{3}) ([0-9]+|-) ""([^""]*)"" ""([^""]*)"" ([0-9]+(?:\.[0-9]+)?)\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex RequestPattern = new Regex(
        @"^([A-Z]+) (\S+) (HTTP/[0-9](?:\.[0-9])?)\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex Ipv4Pattern = new Regex(
        @"^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex HostnamePattern = new Regex(
        @"^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\z",
        RegexOptions.CultureInvariant);

    public static bool IsIpv4(string text)
    {
        return Ipv4Pattern.IsMatch(text);
    }

    public static string ParseHost(string text)
    {
        var match = Ipv4Pattern.Match(text);
        if (match.Success)
        {
            foreach (var octet in match.Groups.Values.Skip(1))
            {
                if (int.Parse(octet.Value, CultureInfo.InvariantCulture) > 255)
                {
                    throw new LogParseException($"bad address \"{text}\"");
                }
            }
            return text;
        }
        if (!HostnamePattern.IsMatch(text))
        {
            throw new LogParseException($"bad host \"{text}\"");
        }
        return text.ToLowerInvariant();
    }

    public static string DashToEmpty(string text)
    {
        return text == "-" ? "" : text;
    }

    public static int ParseStatus(string text)
    {
        var status = int.Parse(text, CultureInfo.InvariantCulture);
        if (status < 100 || status > 599)
        {
            throw new LogParseException($"status {status} is outside 100 to 599");
        }
        return status;
    }

    public static long ParseBytes(string text)
    {
        if (text == "-")
        {
            return 0;
        }
        return long.Parse(text, CultureInfo.InvariantCulture);
    }

    public static string StripQuery(string path)
    {
        var index = path.IndexOf('?');
        if (index == -1)
        {
            return path;
        }
        return path[..index];
    }

    public static (string Method, string Path, string Protocol) ParseRequest(string text)
    {
        var match = RequestPattern.Match(text);
        if (!match.Success)
        {
            throw new LogParseException($"bad request \"{text}\"");
        }
        var method = match.Groups[1].Value;
        if (!Methods.Contains(method))
        {
            throw new LogParseException($"unknown method \"{method}\"");
        }
        var path = match.Groups[2].Value;
        if (!path.StartsWith('/') && path != "*")
        {
            throw new LogParseException($"bad path \"{path}\"");
        }
        return (method, StripQuery(path), match.Groups[3].Value);
    }

    public static LogEntry ParseLine(string line, int lineNumber)
    {
        var match = LinePattern.Match(line);
        if (!match.Success)
        {
            throw new LogParseException("line does not match the access-log format");
        }
        var request = ParseRequest(match.Groups[5].Value);
        return new LogEntry(
            lineNumber,
            ParseHost(match.Groups[1].Value),
            DashToEmpty(match.Groups[3].Value),
            Timestamp.ParseTimestamp(match.Groups[4].Value),
            request.Method,
            request.Path,
            request.Protocol,
            ParseStatus(match.Groups[6].Value),
            ParseBytes(match.Groups[7].Value),
            DashToEmpty(match.Groups[8].Value),
            DashToEmpty(match.Groups[9].Value),
            double.Parse(match.Groups[10].Value, CultureInfo.InvariantCulture));
    }

    public static bool IsBlank(string line)
    {
        return string.IsNullOrWhiteSpace(line);
    }

    public static bool IsComment(string line)
    {
        return line.StartsWith('#');
    }

    public static (List<LogEntry> Entries, List<LineError> Errors) ParseLines(
        IReadOnlyList<string> lines,
        Func<string, int, LogEntry>? parse = null)
    {
        parse ??= ParseLine;
        var entries = new List<LogEntry>();
        var errors = new List<LineError>();
        for (var index = 0; index < lines.Count; index += 1)
        {
            var line = lines[index];
            if (IsBlank(line) || IsComment(line))
            {
                continue;
            }
            try
            {
                entries.Add(parse(line, index + 1));
            }
            catch (LogParseException error)
            {
                errors.Add(new LineError(index + 1, error.Message));
            }
        }
        return (entries, errors);
    }
}
