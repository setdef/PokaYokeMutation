package logsum

import java.util.Locale

object Parser {
  val METHODS: Seq[String] = Seq(
    "GET", "HEAD", "POST", "PUT", "DELETE", "PATCH", "OPTIONS", "CONNECT", "TRACE",
  )

  private val LINE_PATTERN =
    """^(\S+) (\S+) (\S+) \[([^\]]+)\] "([^"]*)" (\d{3}) (\d+|-) "([^"]*)" "([^"]*)" (\d+(?:\.\d+)?)\z""".r
  private val REQUEST_PATTERN = """^([A-Z]+) (\S+) (HTTP/\d(?:\.\d)?)\z""".r
  private val IPV4_PATTERN = """^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})\z""".r
  private val HOSTNAME_PATTERN = """^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\z""".r

  def isIpv4(text: String): Boolean = IPV4_PATTERN.matches(text)

  def parseHost(text: String): String = {
    val found = IPV4_PATTERN.findFirstMatchIn(text)
    if (found.isDefined) {
      for (octet <- found.get.subgroups) {
        if (octet.toInt > 255) {
          throw new LogParseError(s"bad address \"$text\"")
        }
      }
      return text
    }
    if (!HOSTNAME_PATTERN.matches(text)) {
      throw new LogParseError(s"bad host \"$text\"")
    }
    text.toLowerCase(Locale.ROOT)
  }

  def dashToEmpty(text: String): String = if (text == "-") "" else text

  def parseStatus(text: String): Int = {
    val status = text.toInt
    if (status < 100 || status > 599) {
      throw new LogParseError(s"status $status is outside 100 to 599")
    }
    status
  }

  def parseBytes(text: String): Long = {
    if (text == "-") {
      return 0
    }
    text.toLong
  }

  def stripQuery(path: String): String = {
    val index = path.indexOf("?")
    if (index == -1) {
      return path
    }
    path.substring(0, index)
  }

  def parseRequest(text: String): Request = {
    val found = REQUEST_PATTERN.findFirstMatchIn(text)
    if (found.isEmpty) {
      throw new LogParseError(s"bad request \"$text\"")
    }
    val method = found.get.group(1)
    if (!METHODS.contains(method)) {
      throw new LogParseError(s"unknown method \"$method\"")
    }
    val path = found.get.group(2)
    if (!path.startsWith("/") && path != "*") {
      throw new LogParseError(s"bad path \"$path\"")
    }
    Request(method = method, path = stripQuery(path), protocol = found.get.group(3))
  }

  def parseLine(line: String, lineNumber: Int): LogEntry = {
    val found = LINE_PATTERN.findFirstMatchIn(line)
    if (found.isEmpty) {
      throw new LogParseError("line does not match the access-log format")
    }
    val m = found.get
    val request = parseRequest(m.group(5))
    LogEntry(
      lineNumber = lineNumber,
      host = parseHost(m.group(1)),
      user = dashToEmpty(m.group(3)),
      timestamp = Timestamps.parseTimestamp(m.group(4)),
      method = request.method,
      path = request.path,
      protocol = request.protocol,
      status = parseStatus(m.group(6)),
      bytes = parseBytes(m.group(7)),
      referer = dashToEmpty(m.group(8)),
      agent = dashToEmpty(m.group(9)),
      seconds = m.group(10).toDouble,
    )
  }

  def isBlank(line: String): Boolean = line.strip == ""

  def isComment(line: String): Boolean = line.startsWith("#")

  def parseLines(lines: Seq[String], parse: (String, Int) => LogEntry = parseLine): Parsed = {
    val entries = scala.collection.mutable.ArrayBuffer.empty[LogEntry]
    val errors = scala.collection.mutable.ArrayBuffer.empty[LineError]
    for ((line, index) <- lines.zipWithIndex) {
      if (!(isBlank(line) || isComment(line))) {
        try {
          entries += parse(line, index + 1)
        } catch {
          case error: LogParseError =>
            errors += LineError(lineNumber = index + 1, message = error.getMessage)
        }
      }
    }
    Parsed(entries.toSeq, errors.toSeq)
  }
}
