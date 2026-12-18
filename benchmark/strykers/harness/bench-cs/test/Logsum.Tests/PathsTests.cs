namespace Logsum.Tests;

public class PathsTests
{
    [Fact]
    public void NormalizeSegmentReplacesNumbersUuidsAndLongHashes()
    {
        Assert.Equal(":id", Paths.NormalizeSegment("42"));
        Assert.Equal(":uuid", Paths.NormalizeSegment("123e4567-e89b-12d3-a456-426614174000"));
        Assert.Equal(":uuid", Paths.NormalizeSegment("123E4567-E89B-12D3-A456-426614174000"));
        Assert.Equal(":hash", Paths.NormalizeSegment("0123456789abcdef"));
        Assert.Equal(":hash", Paths.NormalizeSegment("0123456789ABCDEF0"));
    }

    [Fact]
    public void NormalizeSegmentKeepsOtherSegments()
    {
        Assert.Equal("users", Paths.NormalizeSegment("users"));
        Assert.Equal("42a", Paths.NormalizeSegment("42a"));
        Assert.Equal("a42", Paths.NormalizeSegment("a42"));
        Assert.Equal("0123456789abcde", Paths.NormalizeSegment("0123456789abcde"));
        Assert.Equal("", Paths.NormalizeSegment(""));
        Assert.Equal("x123e4567-e89b-12d3-a456-426614174000", Paths.NormalizeSegment("x123e4567-e89b-12d3-a456-426614174000"));
        Assert.Equal("123e4567-e89b-12d3-a456-426614174000x", Paths.NormalizeSegment("123e4567-e89b-12d3-a456-426614174000x"));
        Assert.Equal("x0123456789abcdef", Paths.NormalizeSegment("x0123456789abcdef"));
        Assert.Equal("0123456789abcdefx", Paths.NormalizeSegment("0123456789abcdefx"));
    }

    [Fact]
    public void NormalizePathNormalizesEachSegment()
    {
        Assert.Equal("/users/:id/orders/:id", Paths.NormalizePath("/users/42/orders/7"));
        Assert.Equal("/", Paths.NormalizePath("/"));
        Assert.Equal("/a/b", Paths.NormalizePath("/a/b"));
    }

    [Fact]
    public void LimitDepthKeepsAPathWhenDepthIs0()
    {
        Assert.Equal("/a/b/c", Paths.LimitDepth("/a/b/c", 0));
    }

    [Fact]
    public void LimitDepthKeepsAPathThatIsNoDeeperThanTheDepth()
    {
        Assert.Equal("/a/b", Paths.LimitDepth("/a/b", 2));
        Assert.Equal("/a", Paths.LimitDepth("/a", 2));
        Assert.Equal("/", Paths.LimitDepth("/", 1));
    }

    [Fact]
    public void LimitDepthCutsADeeperPath()
    {
        Assert.Equal("/a/b/*", Paths.LimitDepth("/a/b/c", 2));
        Assert.Equal("/a/*", Paths.LimitDepth("/a/b", 1));
    }

    [Fact]
    public void ExtensionOfReturnsTheLowercaseExtensionOfTheLastSegment()
    {
        Assert.Equal("png", Paths.ExtensionOf("/a/logo.PNG"));
        Assert.Equal("", Paths.ExtensionOf("/a.b/c"));
        Assert.Equal("gz", Paths.ExtensionOf("/a/b.tar.gz"));
        Assert.Equal("html", Paths.ExtensionOf("index.html"));
        Assert.Equal("", Paths.ExtensionOf("/a/"));
    }

    [Fact]
    public void KindOfTreatsATrailingSlashAsAPage()
    {
        Assert.Equal("page", Paths.KindOf("/"));
        Assert.Equal("page", Paths.KindOf("/docs/"));
    }

    [Fact]
    public void KindOfTreatsPathsUnderApiAsApi()
    {
        Assert.Equal("api", Paths.KindOf("/api/users"));
        Assert.Equal("api", Paths.KindOf("/api/users.json"));
        Assert.Equal("other", Paths.KindOf("/apix/users"));
    }

    [Fact]
    public void KindOfLooksUpTheExtension()
    {
        foreach (var (extension, kind) in Paths.Kinds)
        {
            Assert.Equal(kind, Paths.KindOf($"/file.{extension}"));
        }
        Assert.Equal("other", Paths.KindOf("/file.zip"));
        Assert.Equal("other", Paths.KindOf("/file"));
    }

    [Fact]
    public void RefererHostReturnsDirectForNoReferer()
    {
        Assert.Equal("direct", Paths.RefererHost(""));
    }

    [Fact]
    public void RefererHostReturnsTheLowercaseHostOfAWebAddress()
    {
        Assert.Equal("example.com", Paths.RefererHost("https://Example.com/start?x=1"));
        Assert.Equal("a.b", Paths.RefererHost("http://a.b:8080/"));
        Assert.Equal("q.example", Paths.RefererHost("HTTP://Q.example?x"));
        Assert.Equal("h.example", Paths.RefererHost("https://h.example#frag"));
    }

    [Fact]
    public void RefererHostReturnsOtherForAnythingElse()
    {
        Assert.Equal("other", Paths.RefererHost("android-app://com.example"));
        Assert.Equal("other", Paths.RefererHost("see https://example.com"));
        Assert.Equal("other", Paths.RefererHost("ftp://example.com"));
    }
}
