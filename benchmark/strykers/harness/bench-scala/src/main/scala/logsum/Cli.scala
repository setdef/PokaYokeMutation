package logsum

import java.io.IOException
import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Path}

final case class Streams(readFile: String => String, out: String => Unit, err: String => Unit)

object Cli {
  def splitLines(text: String): Seq[String] = {
    val lines = text.split("\n", -1).toBuffer
    if (lines.last == "") {
      lines.remove(lines.length - 1)
    }
    lines.map(line => line.replaceAll("\r$", "")).toSeq
  }

  def isFileError(error: Any): Boolean = error.isInstanceOf[IOException]

  def summaryOf(text: String, options: Settings): Summary = {
    val parsed = Parser.parseLines(splitLines(text))
    val entries = Filters.applyFilters(parsed.entries, Filters.buildFilters(options))
    Aggregate.summarize(entries, parsed.errors, options.top, options.bucket, options.normalize, options.depth)
  }

  def run(argv: Seq[String], streams: Streams): Int = {
    try {
      val options = Options.parseOptions(argv)
      if (options.help) {
        streams.out(Options.usage() + "\n")
        return 0
      }
      val summary = summaryOf(streams.readFile(options.file), options)
      val tables = Tables.buildTables(options.sections, summary, options.top, options.minCount)
      streams.out(Render.render(options.format, summary, tables))
      if (summary.errors.isEmpty) 0 else 1
    } catch {
      case error: UsageError =>
        streams.err(s"logsum: ${error.getMessage}\n${Options.usage()}\n")
        2
      case error: Exception if isFileError(error) =>
        streams.err(s"logsum: cannot read file: ${error.getMessage}\n")
        2
    }
  }

  def realStreams(): Streams =
    Streams(
      readFile = path => new String(Files.readAllBytes(Path.of(path)), StandardCharsets.UTF_8),
      out = text => Console.out.print(text),
      err = text => Console.err.print(text),
    )
}
