namespace Logsum.Tests;

public class StatusTextTests
{
    [Fact]
    public void DescribeStatusAddsTheStandardTextToAKnownCode()
    {
        foreach (var (code, text) in StatusText.Texts)
        {
            Assert.Equal($"{code} {text}", StatusText.DescribeStatus(code));
        }
    }

    [Fact]
    public void DescribeStatusSpellsOutAFewCodes()
    {
        Assert.Equal("200 OK", StatusText.DescribeStatus("200"));
        Assert.Equal("201 Created", StatusText.DescribeStatus("201"));
        Assert.Equal("204 No Content", StatusText.DescribeStatus("204"));
        Assert.Equal("206 Partial Content", StatusText.DescribeStatus("206"));
        Assert.Equal("301 Moved Permanently", StatusText.DescribeStatus("301"));
        Assert.Equal("302 Found", StatusText.DescribeStatus("302"));
        Assert.Equal("304 Not Modified", StatusText.DescribeStatus("304"));
        Assert.Equal("400 Bad Request", StatusText.DescribeStatus("400"));
        Assert.Equal("401 Unauthorized", StatusText.DescribeStatus("401"));
        Assert.Equal("403 Forbidden", StatusText.DescribeStatus("403"));
        Assert.Equal("404 Not Found", StatusText.DescribeStatus("404"));
        Assert.Equal("429 Too Many Requests", StatusText.DescribeStatus("429"));
        Assert.Equal("500 Internal Server Error", StatusText.DescribeStatus("500"));
        Assert.Equal("502 Bad Gateway", StatusText.DescribeStatus("502"));
        Assert.Equal("503 Service Unavailable", StatusText.DescribeStatus("503"));
        Assert.Equal("504 Gateway Timeout", StatusText.DescribeStatus("504"));
    }

    [Fact]
    public void DescribeStatusLeavesAnUnknownCodeAlone()
    {
        Assert.Equal("418", StatusText.DescribeStatus("418"));
    }
}
