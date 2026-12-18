package logsum

import Format.{csvField, formatBytes, markdownCell, padLeft, padRight}

object Render {
  def overview(summary: Summary): Seq[String] =
    Seq(
      s"Requests: ${summary.total}",
      s"Bytes sent: ${formatBytes(summary.bytes)}",
      s"Unparsed lines: ${summary.errors.length}",
    )

  def columnWidths(table: Table): Seq[Int] =
    table.headers.zipWithIndex.map((header, column) => {
      val cells = table.rows.map(row => row(column).length)
      (header.length +: cells).max
    })

  def textRow(cells: Seq[String], widths: Seq[Int]): String = {
    val padded = cells.zipWithIndex.map((cell, column) => {
      val width = widths(column)
      if (column == 0) padRight(cell, width) else padLeft(cell, width)
    })
    padded.mkString("  ").stripTrailing
  }

  def renderTextTable(table: Table): Seq[String] = {
    val widths = columnWidths(table)
    if (table.rows.isEmpty) {
      return Seq("", table.title, "-" * table.title.length, "(none)")
    }
    Seq(
      "",
      table.title,
      "-" * table.title.length,
      textRow(table.headers, widths),
    ) ++ table.rows.map(row => textRow(row, widths))
  }

  def renderText(summary: Summary, tables: Seq[Table]): String = {
    val lines = overview(summary).toBuffer
    for (table <- tables) {
      lines ++= renderTextTable(table)
    }
    lines.mkString("\n") + "\n"
  }

  def rowObject(headers: Seq[String], row: Seq[String]): ujson.Obj = {
    val obj = ujson.Obj()
    headers.zipWithIndex.foreach((header, column) => {
      obj(header) = row(column)
    })
    obj
  }

  def renderJson(summary: Summary, tables: Seq[Table]): String = {
    val sections = ujson.Obj()
    for (table <- tables) {
      sections(table.name) = ujson.Arr.from(table.rows.map(row => rowObject(table.headers, row)))
    }
    val document = ujson.Obj(
      "requests" -> summary.total,
      "bytes" -> summary.bytes.toDouble,
      "unparsed" -> summary.errors.length,
      "sections" -> sections,
    )
    ujson.write(document, indent = 2) + "\n"
  }

  def csvLine(cells: Seq[String]): String = cells.map(csvField).mkString(",")

  def renderCsv(tables: Seq[Table]): String = {
    val lines = scala.collection.mutable.ArrayBuffer("section," + csvLine(Seq("label", "value", "extra")))
    for (table <- tables) {
      for (row <- table.rows) {
        lines += csvLine(table.name +: row)
      }
    }
    lines.mkString("\n") + "\n"
  }

  def markdownRow(cells: Seq[String]): String = "| " + cells.map(markdownCell).mkString(" | ") + " |"

  def renderMarkdownTable(table: Table): Seq[String] = {
    val divider = markdownRow(table.headers.map(_ => "---"))
    Seq(
      "",
      s"## ${table.title}",
      "",
      markdownRow(table.headers),
      divider,
    ) ++ table.rows.map(markdownRow)
  }

  def renderMarkdown(summary: Summary, tables: Seq[Table]): String = {
    val lines = overview(summary).map(line => s"- $line").toBuffer
    for (table <- tables) {
      lines ++= renderMarkdownTable(table)
    }
    lines.mkString("\n") + "\n"
  }

  def render(format: String, summary: Summary, tables: Seq[Table]): String = {
    if (format == "json") {
      return renderJson(summary, tables)
    }
    if (format == "csv") {
      return renderCsv(tables)
    }
    if (format == "markdown") {
      return renderMarkdown(summary, tables)
    }
    renderText(summary, tables)
  }
}
