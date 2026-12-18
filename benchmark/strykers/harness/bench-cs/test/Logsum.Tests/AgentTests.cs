namespace Logsum.Tests;

public class AgentTests
{
    [Theory]
    [InlineData("", "none")]
    [InlineData("Googlebot/2.1", "bot")]
    [InlineData("Some Spider 1.0", "bot")]
    [InlineData("WebCrawler", "bot")]
    [InlineData("curl/8.4.0", "tool")]
    [InlineData("Wget/1.21", "tool")]
    [InlineData("Mozilla/5.0 Chrome/120.0 Safari/537.36 Edg/120.0", "Edge")]
    [InlineData("Mozilla/5.0 Gecko/20100101 Firefox/121.0", "Firefox")]
    [InlineData("Mozilla/5.0 Chrome/120.0 Safari/537.36", "Chrome")]
    [InlineData("Mozilla/5.0 Version/17.0 Safari/605.1.15", "Safari")]
    [InlineData("Lynx/2.9", "other")]
    public void AgentFamilySortsAgents(string agent, string family)
    {
        Assert.Equal(family, Agent.AgentFamily(agent));
    }

    [Fact]
    public void AgentFamilyIgnoresCase()
    {
        Assert.Equal("bot", Agent.AgentFamily("GOOGLEBOT"));
        Assert.Equal("tool", Agent.AgentFamily("CURL/8"));
        Assert.Equal("Firefox", Agent.AgentFamily("FIREFOX/1"));
    }

    [Fact]
    public void AgentFamilyPutsABotBeforeABrowser()
    {
        Assert.Equal("bot", Agent.AgentFamily("Chrome/1 bot"));
    }

    [Theory]
    [InlineData("Mozilla/5.0 (Linux; Android 14)", "Android")]
    [InlineData("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", "iOS")]
    [InlineData("Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X)", "iOS")]
    [InlineData("Mozilla/5.0 (Windows NT 10.0)", "Windows")]
    [InlineData("Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)", "macOS")]
    [InlineData("Mozilla/5.0 (Mac OS X)", "macOS")]
    [InlineData("Mozilla/5.0 (X11; Linux x86_64)", "Linux")]
    [InlineData("curl/8.4.0", "unknown")]
    [InlineData("", "unknown")]
    public void OsFamilySortsAgents(string agent, string family)
    {
        Assert.Equal(family, Agent.OsFamily(agent));
    }
}
