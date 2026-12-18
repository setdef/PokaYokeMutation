import { describe, expect, it } from "vitest";
import {
  columnWidths,
  csvLine,
  markdownRow,
  overview,
  render,
  renderCsv,
  renderJson,
  renderMarkdown,
  renderMarkdownTable,
  renderText,
  renderTextTable,
  rowObject,
  textRow,
} from "../src/render.js";
import type { Table } from "../src/types.js";
import { summary } from "./support.js";

const table: Table = {
  name: "path",
  title: "Requests by path",
  headers: ["key", "requests"],
  rows: [
    ["/index.html", "12"],
    ["/a", "3"],
  ],
};

const empty: Table = { name: "errors", title: "Errors", headers: ["line", "problem"], rows: [] };
const totals = summary({ total: 15, bytes: 2048, errors: [{ lineNumber: 1, message: "x" }] });

describe("overview", () => {
  it("lists requests, bytes, and unparsed lines", () => {
    expect(overview(totals)).toEqual(["Requests: 15", "Bytes sent: 2.0 KiB", "Unparsed lines: 1"]);
  });
});

describe("columnWidths", () => {
  it("takes the widest of the header and the cells", () => {
    expect(columnWidths(table)).toEqual([11, 8]);
    expect(columnWidths(empty)).toEqual([4, 7]);
  });
});

describe("textRow", () => {
  it("left-aligns the first column, right-aligns the rest, and trims the end", () => {
    expect(textRow(["a", "1"], [3, 4])).toBe("a       1");
    expect(textRow(["a", "b", "c"], [2, 2, 2])).toBe("a    b   c");
    expect(textRow(["a", ""], [3, 2])).toBe("a");
  });
});

describe("renderTextTable", () => {
  it("draws a title, an underline, headers, and rows", () => {
    expect(renderTextTable(table)).toEqual([
      "",
      "Requests by path",
      "----------------",
      "key          requests",
      "/index.html        12",
      "/a                  3",
    ]);
  });

  it("says none for a table with no rows", () => {
    expect(renderTextTable(empty)).toEqual(["", "Errors", "------", "(none)"]);
  });
});

describe("renderText", () => {
  it("joins the overview and the tables", () => {
    expect(renderText(totals, [empty])).toBe(
      "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n\nErrors\n------\n(none)\n",
    );
  });

  it("prints only the overview when there are no tables", () => {
    expect(renderText(totals, [])).toBe("Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n");
  });
});

describe("rowObject", () => {
  it("pairs headers with cells", () => {
    expect(rowObject(["a", "b"], ["1", "2"])).toEqual({ a: "1", b: "2" });
  });
});

describe("renderJson", () => {
  it("writes the totals and each section", () => {
    const parsed = JSON.parse(renderJson(totals, [table, empty]));
    expect(parsed).toEqual({
      requests: 15,
      bytes: 2048,
      unparsed: 1,
      sections: {
        path: [
          { key: "/index.html", requests: "12" },
          { key: "/a", requests: "3" },
        ],
        errors: [],
      },
    });
  });

  it("indents by two spaces and ends with a newline", () => {
    const text = renderJson(totals, []);
    expect(text.startsWith('{\n  "requests": 15')).toBe(true);
    expect(text.endsWith("}\n")).toBe(true);
  });
});

describe("csv", () => {
  it("quotes only what needs it", () => {
    expect(csvLine(["a", "b,c"])).toBe('a,"b,c"');
  });

  it("writes a header and a row for each table row", () => {
    expect(renderCsv([table, empty])).toBe("section,label,value,extra\npath,/index.html,12\npath,/a,3\n");
  });

  it("writes only the header for no tables", () => {
    expect(renderCsv([])).toBe("section,label,value,extra\n");
  });
});

describe("markdown", () => {
  it("writes a row", () => {
    expect(markdownRow(["a", "b|c"])).toBe("| a | b\\|c |");
  });

  it("writes a table with a divider", () => {
    expect(renderMarkdownTable(table)).toEqual([
      "",
      "## Requests by path",
      "",
      "| key | requests |",
      "| --- | --- |",
      "| /index.html | 12 |",
      "| /a | 3 |",
    ]);
  });

  it("writes the overview as a list, then the tables", () => {
    expect(renderMarkdown(totals, [empty])).toBe(
      "- Requests: 15\n- Bytes sent: 2.0 KiB\n- Unparsed lines: 1\n\n## Errors\n\n| line | problem |\n| --- | --- |\n",
    );
  });
});

describe("render", () => {
  it("picks the format", () => {
    expect(render("text", totals, [table])).toBe(renderText(totals, [table]));
    expect(render("json", totals, [table])).toBe(renderJson(totals, [table]));
    expect(render("csv", totals, [table])).toBe(renderCsv([table]));
    expect(render("markdown", totals, [table])).toBe(renderMarkdown(totals, [table]));
  });

  it("falls back to text", () => {
    expect(render("anything", totals, [table])).toBe(renderText(totals, [table]));
  });
});
