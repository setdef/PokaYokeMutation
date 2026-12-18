namespace Logsum;

public static class Agent
{
    public static string OsFamily(string agent)
    {
        var lower = agent.ToLowerInvariant();
        if (lower.Contains("android"))
        {
            return "Android";
        }
        if (lower.Contains("iphone") || lower.Contains("ipad"))
        {
            return "iOS";
        }
        if (lower.Contains("windows"))
        {
            return "Windows";
        }
        if (lower.Contains("mac os x") || lower.Contains("macintosh"))
        {
            return "macOS";
        }
        if (lower.Contains("linux"))
        {
            return "Linux";
        }
        return "unknown";
    }

    public static string AgentFamily(string agent)
    {
        if (agent == "")
        {
            return "none";
        }
        var lower = agent.ToLowerInvariant();
        if (lower.Contains("bot") || lower.Contains("spider") || lower.Contains("crawler"))
        {
            return "bot";
        }
        if (lower.StartsWith("curl/", StringComparison.Ordinal) || lower.StartsWith("wget/", StringComparison.Ordinal))
        {
            return "tool";
        }
        if (lower.Contains("edg/"))
        {
            return "Edge";
        }
        if (lower.Contains("firefox/"))
        {
            return "Firefox";
        }
        if (lower.Contains("chrome/"))
        {
            return "Chrome";
        }
        if (lower.Contains("safari/"))
        {
            return "Safari";
        }
        return "other";
    }
}
