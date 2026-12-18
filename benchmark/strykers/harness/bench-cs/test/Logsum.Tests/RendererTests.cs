using System.Text.Json.Nodes;

namespace Logsum.Tests;

public class RendererTests
{
    private static readonly Table Path = new(
        "path",
        "Requests by path",
        ["key", "requests"],
        [["/index.html", "12"], ["/a", "3"]]);

    private static readonly Table Empty = new("errors", "Errors", ["line", "problem"], []);

    private static readonly Summary Totals = Support.Summary() with { Total = 15, Bytes = 2048, Errors = [new LineError(1, "x")] };

    [Fact]
    public void OverviewListsRequestsBytesAndUnparsedLines()
    {
        Assert.Equal(["Requests: 15", "Bytes sent: 2.0 KiB", "Unparsed lines: 1"], Renderer.Overview(Totals));
    }

    [Fact]
    public void ColumnWidthsTakesTheWidestOfTheHeaderAndTheCells()
    {
        Assert.Equal([11, 8], Renderer.ColumnWidths(Path));
        Assert.Equal([4, 7], Renderer.ColumnWidths(Empty));
    }

    [Fact]
    public void TextRowLeftAlignsTheFirstColumnRightAlignsTheRestAndTrimsTheEnd()
    {
        Assert.Equal("a       1", Renderer.TextRow(["a", "1"], [3, 4]));
        Assert.Equal("a    b   c", Renderer.TextRow(["a", "b", "c"], [2, 2, 2]));
        Assert.Equal("a", Renderer.TextRow(["a", ""], [3, 2]));
    }

    [Fact]
    public void RenderTextTableDrawsATitleAnUnderlineHeadersAndRows()
    {
        Assert.Equal(
            [
                "",
                "Requests by path",
                "----------------",
                "key          requests",
                "/index.html        12",
                "/a                  3",
            ],
            Renderer.RenderTextTable(Path));
    }

    [Fact]
    public void RenderTextTableSaysNoneForATableWithNoRows()
    {
        Assert.Equal(["", "Errors", "------", "(none)"], Renderer.RenderTextTable(Empty));
    }

    [Fact]
    public void RenderTextJoinsTheOverviewAndTheTables()
    {
        Assert.Equal(
            "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n\nErrors\n------\n(none)\n",
            Renderer.RenderText(Totals, [Empty]));
    }

    [Fact]
    public void RenderTextPrintsOnlyTheOverviewWhenThereAreNoTables()
    {
        Assert.Equal("Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n", Renderer.RenderText(Totals, []));
    }

    [Fact]
    public void RowObjectPairsHeadersWithCells()
    {
        Assert.True(JsonNode.DeepEquals(JsonNode.Parse("""{ "a": "1", "b": "2" }"""), Renderer.RowObject(["a", "b"], ["1", "2"])));
    }

    [Fact]
    public void RenderJsonWritesTheTotalsAndEachSection()
    {
        var parsed = JsonNode.Parse(Renderer.RenderJson(Totals, [Path, Empty]));
        Assert.True(JsonNode.DeepEquals(
            JsonNode.Parse("""
                {
                  "requests": 15,
                  "bytes": 2048,
                  "unparsed": 1,
                  "sections": {
                    "path": [
                      { "key": "/index.html", "requests": "12" },
                      { "key": "/a", "requests": "3" }
                    ],
                    "errors": []
                  }
                }
                """),
            parsed));
    }

    [Fact]
    public void RenderJsonIndentsByTwoSpacesAndEndsWithANewline()
    {
        var text = Renderer.RenderJson(Totals, []);
        Assert.StartsWith("{\n  \"requests\": 15", text);
        Assert.EndsWith("}\n", text);
    }

    [Fact]
    public void CsvQuotesOnlyWhatNeedsIt()
    {
        Assert.Equal("a,\"b,c\"", Renderer.CsvLine(["a", "b,c"]));
    }

    [Fact]
    public void CsvWritesAHeaderAndARowForEachTableRow()
    {
        Assert.Equal("section,label,value,extra\npath,/index.html,12\npath,/a,3\n", Renderer.RenderCsv([Path, Empty]));
    }

    [Fact]
    public void CsvWritesOnlyTheHeaderForNoTables()
    {
        Assert.Equal("section,label,value,extra\n", Renderer.RenderCsv([]));
    }

    [Fact]
    public void MarkdownWritesARow()
    {
        Assert.Equal("| a | b\\|c |", Renderer.MarkdownRow(["a", "b|c"]));
    }

    [Fact]
    public void MarkdownWritesATableWithADivider()
    {
        Assert.Equal(
            [
                "",
                "## Requests by path",
                "",
                "| key | requests |",
                "| --- | --- |",
                "| /index.html | 12 |",
                "| /a | 3 |",
            ],
            Renderer.RenderMarkdownTable(Path));
    }

    [Fact]
    public void MarkdownWritesTheOverviewAsAListThenTheTables()
    {
        Assert.Equal(
            "- Requests: 15\n- Bytes sent: 2.0 KiB\n- Unparsed lines: 1\n\n## Errors\n\n| line | problem |\n| --- | --- |\n",
            Renderer.RenderMarkdown(Totals, [Empty]));
    }

    [Fact]
    public void RenderPicksTheFormat()
    {
        Assert.Equal(Renderer.RenderText(Totals, [Path]), Renderer.Render("text", Totals, [Path]));
        Assert.Equal(Renderer.RenderJson(Totals, [Path]), Renderer.Render("json", Totals, [Path]));
        Assert.Equal(Renderer.RenderCsv([Path]), Renderer.Render("csv", Totals, [Path]));
        Assert.Equal(Renderer.RenderMarkdown(Totals, [Path]), Renderer.Render("markdown", Totals, [Path]));
    }

    [Fact]
    public void RenderFallsBackToText()
    {
        Assert.Equal(Renderer.RenderText(Totals, [Path]), Renderer.Render("anything", Totals, [Path]));
    }
}
