# frozen_string_literal: true

require "json"
require_relative "format"
require_relative "types"

module Logsum
  module_function

  def overview(summary)
    [
      "Requests: #{summary.total}",
      "Bytes sent: #{format_bytes(summary.bytes)}",
      "Unparsed lines: #{summary.errors.length}"
    ]
  end

  def column_widths(table)
    table.headers.each_with_index.map do |header, column|
      cells = table.rows.map { |row| row[column].length }
      [header.length, *cells].max
    end
  end

  def text_row(cells, widths)
    padded = cells.each_with_index.map do |cell, column|
      width = widths[column]
      column == 0 ? pad_right(cell, width) : pad_left(cell, width)
    end
    padded.join("  ").rstrip
  end

  def render_text_table(table)
    widths = column_widths(table)
    return ["", table.title, "-" * table.title.length, "(none)"] if table.rows.empty?

    [
      "",
      table.title,
      "-" * table.title.length,
      text_row(table.headers, widths),
      *table.rows.map { |row| text_row(row, widths) }
    ]
  end

  def render_text(summary, tables)
    lines = overview(summary)
    tables.each do |table|
      lines.push(*render_text_table(table))
    end
    lines.join("\n") + "\n"
  end

  def row_object(headers, row)
    object = {}
    headers.each_with_index do |header, column|
      object[header] = row[column]
    end
    object
  end

  def render_json(summary, tables)
    sections = {}
    tables.each do |table|
      sections[table.name] = table.rows.map { |row| row_object(table.headers, row) }
    end
    document = {
      requests: summary.total,
      bytes: summary.bytes,
      unparsed: summary.errors.length,
      sections: sections
    }
    JSON.pretty_generate(document) + "\n"
  end

  def csv_line(cells)
    cells.map { |cell| csv_field(cell) }.join(",")
  end

  def render_csv(tables)
    lines = ["section," + csv_line(%w[label value extra])]
    tables.each do |table|
      table.rows.each do |row|
        lines.push(csv_line([table.name, *row]))
      end
    end
    lines.join("\n") + "\n"
  end

  def markdown_row(cells)
    "| " + cells.map { |cell| markdown_cell(cell) }.join(" | ") + " |"
  end

  def render_markdown_table(table)
    divider = markdown_row(table.headers.map { "---" })
    [
      "",
      "## #{table.title}",
      "",
      markdown_row(table.headers),
      divider,
      *table.rows.map { |row| markdown_row(row) }
    ]
  end

  def render_markdown(summary, tables)
    lines = overview(summary).map { |line| "- #{line}" }
    tables.each do |table|
      lines.push(*render_markdown_table(table))
    end
    lines.join("\n") + "\n"
  end

  def render(format, summary, tables)
    return render_json(summary, tables) if format == "json"
    return render_csv(tables) if format == "csv"
    return render_markdown(summary, tables) if format == "markdown"

    render_text(summary, tables)
  end
end
