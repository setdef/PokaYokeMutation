using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Encodings.Web;

namespace Logsum;

public static class Renderer
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = true,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
        NewLine = "\n",
    };

    public static List<string> Overview(Summary summary)
    {
        return
        [
            $"Requests: {summary.Total}",
            $"Bytes sent: {Format.FormatBytes(summary.Bytes)}",
            $"Unparsed lines: {summary.Errors.Count}",
        ];
    }

    public static int[] ColumnWidths(Table table)
    {
        return table.Headers.Select((header, column) =>
        {
            var cells = table.Rows.Select(row => row[column].Length);
            return Math.Max(header.Length, cells.DefaultIfEmpty(0).Max());
        }).ToArray();
    }

    public static string TextRow(IReadOnlyList<string> cells, IReadOnlyList<int> widths)
    {
        var padded = cells.Select((cell, column) =>
        {
            var width = widths[column];
            return column == 0 ? Format.PadRight(cell, width) : Format.PadLeft(cell, width);
        });
        return string.Join("  ", padded).TrimEnd();
    }

    public static List<string> RenderTextTable(Table table)
    {
        var widths = ColumnWidths(table);
        if (table.Rows.Count == 0)
        {
            return ["", table.Title, new string('-', table.Title.Length), "(none)"];
        }
        return
        [
            "",
            table.Title,
            new string('-', table.Title.Length),
            TextRow(table.Headers, widths),
            .. table.Rows.Select(row => TextRow(row, widths)),
        ];
    }

    public static string RenderText(Summary summary, IReadOnlyList<Table> tables)
    {
        var lines = Overview(summary);
        foreach (var table in tables)
        {
            lines.AddRange(RenderTextTable(table));
        }
        return string.Join("\n", lines) + "\n";
    }

    public static JsonObject RowObject(IReadOnlyList<string> headers, IReadOnlyList<string> row)
    {
        var result = new JsonObject();
        for (var column = 0; column < headers.Count; column += 1)
        {
            result[headers[column]] = row[column];
        }
        return result;
    }

    public static string RenderJson(Summary summary, IReadOnlyList<Table> tables)
    {
        var sections = new JsonObject();
        foreach (var table in tables)
        {
            sections[table.Name] = new JsonArray(table.Rows.Select(row => (JsonNode)RowObject(table.Headers, row)).ToArray());
        }
        var document = new JsonObject
        {
            ["requests"] = summary.Total,
            ["bytes"] = summary.Bytes,
            ["unparsed"] = summary.Errors.Count,
            ["sections"] = sections,
        };
        return document.ToJsonString(JsonOptions) + "\n";
    }

    public static string CsvLine(IReadOnlyList<string> cells)
    {
        return string.Join(",", cells.Select(Format.CsvField));
    }

    public static string RenderCsv(IReadOnlyList<Table> tables)
    {
        var lines = new List<string> { "section," + CsvLine(["label", "value", "extra"]) };
        foreach (var table in tables)
        {
            foreach (var row in table.Rows)
            {
                lines.Add(CsvLine([table.Name, .. row]));
            }
        }
        return string.Join("\n", lines) + "\n";
    }

    public static string MarkdownRow(IReadOnlyList<string> cells)
    {
        return "| " + string.Join(" | ", cells.Select(Format.MarkdownCell)) + " |";
    }

    public static List<string> RenderMarkdownTable(Table table)
    {
        var divider = MarkdownRow(table.Headers.Select(_ => "---").ToList());
        return
        [
            "",
            $"## {table.Title}",
            "",
            MarkdownRow(table.Headers),
            divider,
            .. table.Rows.Select(row => MarkdownRow(row)),
        ];
    }

    public static string RenderMarkdown(Summary summary, IReadOnlyList<Table> tables)
    {
        var lines = Overview(summary).Select(line => $"- {line}").ToList();
        foreach (var table in tables)
        {
            lines.AddRange(RenderMarkdownTable(table));
        }
        return string.Join("\n", lines) + "\n";
    }

    public static string Render(string format, Summary summary, IReadOnlyList<Table> tables)
    {
        if (format == "json")
        {
            return RenderJson(summary, tables);
        }
        if (format == "csv")
        {
            return RenderCsv(tables);
        }
        if (format == "markdown")
        {
            return RenderMarkdown(summary, tables);
        }
        return RenderText(summary, tables);
    }
}
