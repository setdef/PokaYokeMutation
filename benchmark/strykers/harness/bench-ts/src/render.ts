import { csvField, formatBytes, markdownCell, padLeft, padRight } from "./format.js";
import type { Summary, Table } from "./types.js";

export function overview(summary: Summary): string[] {
  return [
    `Requests: ${summary.total}`,
    `Bytes sent: ${formatBytes(summary.bytes)}`,
    `Unparsed lines: ${summary.errors.length}`,
  ];
}

export function columnWidths(table: Table): number[] {
  return table.headers.map((header, column) => {
    const cells = table.rows.map((row) => (row[column] as string).length);
    return Math.max(header.length, ...cells);
  });
}

export function textRow(cells: string[], widths: number[]): string {
  const padded = cells.map((cell, column) => {
    const width = widths[column] as number;
    return column === 0 ? padRight(cell, width) : padLeft(cell, width);
  });
  return padded.join("  ").trimEnd();
}

export function renderTextTable(table: Table): string[] {
  const widths = columnWidths(table);
  if (table.rows.length === 0) {
    return ["", table.title, "-".repeat(table.title.length), "(none)"];
  }
  return [
    "",
    table.title,
    "-".repeat(table.title.length),
    textRow(table.headers, widths),
    ...table.rows.map((row) => textRow(row, widths)),
  ];
}

export function renderText(summary: Summary, tables: Table[]): string {
  const lines = overview(summary);
  for (const table of tables) {
    lines.push(...renderTextTable(table));
  }
  return lines.join("\n") + "\n";
}

export function rowObject(headers: string[], row: string[]): Record<string, string> {
  const object: Record<string, string> = {};
  headers.forEach((header, column) => {
    object[header] = row[column] as string;
  });
  return object;
}

export function renderJson(summary: Summary, tables: Table[]): string {
  const sections: Record<string, Record<string, string>[]> = {};
  for (const table of tables) {
    sections[table.name] = table.rows.map((row) => rowObject(table.headers, row));
  }
  const document = {
    requests: summary.total,
    bytes: summary.bytes,
    unparsed: summary.errors.length,
    sections,
  };
  return JSON.stringify(document, null, 2) + "\n";
}

export function csvLine(cells: string[]): string {
  return cells.map(csvField).join(",");
}

export function renderCsv(tables: Table[]): string {
  const lines = ["section," + csvLine(["label", "value", "extra"])];
  for (const table of tables) {
    for (const row of table.rows) {
      lines.push(csvLine([table.name, ...row]));
    }
  }
  return lines.join("\n") + "\n";
}

export function markdownRow(cells: string[]): string {
  return "| " + cells.map(markdownCell).join(" | ") + " |";
}

export function renderMarkdownTable(table: Table): string[] {
  const divider = markdownRow(table.headers.map(() => "---"));
  return [
    "",
    `## ${table.title}`,
    "",
    markdownRow(table.headers),
    divider,
    ...table.rows.map(markdownRow),
  ];
}

export function renderMarkdown(summary: Summary, tables: Table[]): string {
  const lines = overview(summary).map((line) => `- ${line}`);
  for (const table of tables) {
    lines.push(...renderMarkdownTable(table));
  }
  return lines.join("\n") + "\n";
}

export function render(format: string, summary: Summary, tables: Table[]): string {
  if (format === "json") {
    return renderJson(summary, tables);
  }
  if (format === "csv") {
    return renderCsv(tables);
  }
  if (format === "markdown") {
    return renderMarkdown(summary, tables);
  }
  return renderText(summary, tables);
}
