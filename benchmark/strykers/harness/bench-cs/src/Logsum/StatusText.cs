namespace Logsum;

public static class StatusText
{
    public static readonly Dictionary<string, string> Texts = new()
    {
        ["200"] = "OK",
        ["201"] = "Created",
        ["204"] = "No Content",
        ["206"] = "Partial Content",
        ["301"] = "Moved Permanently",
        ["302"] = "Found",
        ["304"] = "Not Modified",
        ["400"] = "Bad Request",
        ["401"] = "Unauthorized",
        ["403"] = "Forbidden",
        ["404"] = "Not Found",
        ["429"] = "Too Many Requests",
        ["500"] = "Internal Server Error",
        ["502"] = "Bad Gateway",
        ["503"] = "Service Unavailable",
        ["504"] = "Gateway Timeout",
    };

    public static string DescribeStatus(string code)
    {
        return Texts.TryGetValue(code, out var text) ? $"{code} {text}" : code;
    }
}
