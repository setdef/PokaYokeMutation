using System.Text.RegularExpressions;

namespace Logsum;

public static class Paths
{
    private static readonly Regex NumberSegment = new Regex(@"^[0-9]+\z", RegexOptions.CultureInvariant);

    private static readonly Regex UuidSegment = new Regex(
        @"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z",
        RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

    private static readonly Regex HashSegment = new Regex(
        @"^[0-9a-f]{16,}\z",
        RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

    private static readonly Regex RefererPattern = new Regex(
        @"^https?://([^/:?#]+)",
        RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

    public static readonly Dictionary<string, string> Kinds = new()
    {
        ["html"] = "page",
        ["htm"] = "page",
        ["css"] = "style",
        ["js"] = "script",
        ["mjs"] = "script",
        ["png"] = "image",
        ["jpg"] = "image",
        ["jpeg"] = "image",
        ["gif"] = "image",
        ["svg"] = "image",
        ["webp"] = "image",
        ["ico"] = "image",
        ["woff"] = "font",
        ["woff2"] = "font",
        ["json"] = "data",
        ["xml"] = "data",
    };

    public static string NormalizeSegment(string segment)
    {
        if (NumberSegment.IsMatch(segment))
        {
            return ":id";
        }
        if (UuidSegment.IsMatch(segment))
        {
            return ":uuid";
        }
        if (HashSegment.IsMatch(segment))
        {
            return ":hash";
        }
        return segment;
    }

    public static string LimitDepth(string path, int depth)
    {
        if (depth == 0)
        {
            return path;
        }
        var segments = path.Split('/');
        if (segments.Length <= depth + 1)
        {
            return path;
        }
        return string.Join("/", segments.Take(depth + 1)) + "/*";
    }

    public static string NormalizePath(string path)
    {
        return string.Join("/", path.Split('/').Select(NormalizeSegment));
    }

    public static string ExtensionOf(string path)
    {
        var name = path[(path.LastIndexOf('/') + 1)..];
        var dot = name.LastIndexOf('.');
        if (dot == -1)
        {
            return "";
        }
        return name[(dot + 1)..].ToLowerInvariant();
    }

    public static string KindOf(string path)
    {
        if (path.EndsWith('/'))
        {
            return "page";
        }
        if (path.StartsWith("/api/", StringComparison.Ordinal))
        {
            return "api";
        }
        return Kinds.GetValueOrDefault(ExtensionOf(path), "other");
    }

    public static string RefererHost(string referer)
    {
        if (referer == "")
        {
            return "direct";
        }
        var match = RefererPattern.Match(referer);
        if (!match.Success)
        {
            return "other";
        }
        return match.Groups[1].Value.ToLowerInvariant();
    }
}
