package logsum

import Format.{bar, formatBytes, formatDuration, formatPercent, formatSeconds}

object Tables {
  val TITLES: Map[String, String] = Map(
    "status" -> "Requests by status",
    "class" -> "Requests by status class",
    "method" -> "Requests by method",
    "path" -> "Requests by path",
    "host" -> "Requests by host",
    "agent" -> "Requests by user agent",
    "os" -> "Requests by operating system",
    "weekday" -> "Requests by day of the week",
    "avgtime" -> "Slowest paths on average",
    "hour" -> "Requests by time",
    "latency" -> "Response time",
    "slow" -> "Slowest requests",
    "large" -> "Largest responses",
    "errors" -> "Lines that did not parse",
    "type" -> "Requests by kind of file",
    "referer" -> "Requests by referer",
    "bandwidth" -> "Bytes sent by path",
    "peak" -> "Busiest minutes",
    "errorrate" -> "Server errors by time",
    "session" -> "Longest sessions",
  )

  def countTable(name: String, counts: Seq[Count], total: Long, limit: Int, minCount: Int): Table = {
    val shown = counts.filter(item => item.count >= minCount).take(limit)
    val most = (0L +: shown.map(item => item.count)).max
    val rows = shown.map(item =>
      Seq(
        item.key,
        item.count.toString,
        formatPercent(item.count, total),
        bar(item.count, most, 20),
      )
    )
    Table(name = name, title = TITLES(name), headers = Seq("key", "requests", "share", "chart"), rows = rows)
  }

  def requestText(entry: LogEntry): String = s"${entry.method} ${entry.path}"

  def slowTable(entries: Seq[LogEntry]): Table = {
    val rows = entries.map(entry =>
      Seq(
        entry.lineNumber.toString,
        formatSeconds(entry.seconds),
        requestText(entry),
        entry.status.toString,
      )
    )
    Table(name = "slow", title = TITLES("slow"), headers = Seq("line", "time", "request", "status"), rows = rows)
  }

  def largeTable(entries: Seq[LogEntry]): Table = {
    val rows = entries.map(entry =>
      Seq(
        entry.lineNumber.toString,
        formatBytes(entry.bytes),
        requestText(entry),
        entry.status.toString,
      )
    )
    Table(name = "large", title = TITLES("large"), headers = Seq("line", "size", "request", "status"), rows = rows)
  }

  def latencyTable(latency: Latency): Table = {
    val rows = Seq(
      Seq("min", formatSeconds(latency.min)),
      Seq("mean", formatSeconds(latency.mean)),
      Seq("p50", formatSeconds(latency.p50)),
      Seq("p90", formatSeconds(latency.p90)),
      Seq("p99", formatSeconds(latency.p99)),
      Seq("max", formatSeconds(latency.max)),
    )
    Table(name = "latency", title = TITLES("latency"), headers = Seq("statistic", "time"), rows = rows)
  }

  def errorTable(errors: Seq[LineError], limit: Int): Table = {
    val rows = errors.take(limit).map(error => Seq(error.lineNumber.toString, error.message))
    Table(name = "errors", title = TITLES("errors"), headers = Seq("line", "problem"), rows = rows)
  }

  def bandwidthTable(counts: Seq[Count], bytes: Long, limit: Int): Table = {
    val rows = counts
      .take(limit)
      .map(item => Seq(item.key, formatBytes(item.count), formatPercent(item.count, bytes)))
    Table(name = "bandwidth", title = TITLES("bandwidth"), headers = Seq("key", "bytes", "share"), rows = rows)
  }

  def rateTable(rates: Seq[Rate], limit: Int): Table = {
    val rows = rates
      .take(limit)
      .map(rate => Seq(rate.key, rate.total.toString, rate.failures.toString, formatPercent(rate.failures, rate.total)))
    Table(name = "errorrate", title = TITLES("errorrate"), headers = Seq("key", "requests", "failures", "rate"), rows = rows)
  }

  def sessionTable(sessions: Seq[Session]): Table = {
    val rows = sessions.map(session =>
      Seq(
        session.host,
        session.requests.toString,
        Timestamps.bucketLabel(session.first, "minute"),
        formatDuration(session.end - session.start),
      )
    )
    Table(name = "session", title = TITLES("session"), headers = Seq("host", "requests", "started", "length"), rows = rows)
  }

  def statusTable(counts: Seq[Count], total: Long, limit: Int, minCount: Int): Table = {
    val table = countTable("status", counts, total, limit, minCount)
    table.copy(rows = table.rows.map(row => row.updated(0, StatusText.describeStatus(row(0)))))
  }

  def timingTable(timings: Seq[Timing], limit: Int): Table = {
    val rows = timings
      .take(limit)
      .map(timing => Seq(timing.key, timing.requests.toString, formatSeconds(timing.mean), formatSeconds(timing.max)))
    Table(name = "avgtime", title = TITLES("avgtime"), headers = Seq("key", "requests", "mean", "max"), rows = rows)
  }

  def buildTable(name: String, summary: Summary, limit: Int, minCount: Int): Table =
    name match {
      case "status" =>
        statusTable(summary.statuses, summary.total, limit, minCount)
      case "class" =>
        countTable(name, summary.classes, summary.total, limit, minCount)
      case "method" =>
        countTable(name, summary.methods, summary.total, limit, minCount)
      case "path" =>
        countTable(name, summary.paths, summary.total, limit, minCount)
      case "host" =>
        countTable(name, summary.hosts, summary.total, limit, minCount)
      case "agent" =>
        countTable(name, summary.agents, summary.total, limit, minCount)
      case "hour" =>
        countTable(name, summary.buckets, summary.total, limit, minCount)
      case "os" =>
        countTable(name, summary.systems, summary.total, limit, minCount)
      case "weekday" =>
        countTable(name, summary.weekdays, summary.total, limit, minCount)
      case "avgtime" =>
        timingTable(summary.timings, limit)
      case "latency" =>
        latencyTable(summary.latency)
      case "slow" =>
        slowTable(summary.slowest)
      case "large" =>
        largeTable(summary.largest)
      case "type" =>
        countTable(name, summary.kinds, summary.total, limit, minCount)
      case "referer" =>
        countTable(name, summary.referers, summary.total, limit, minCount)
      case "bandwidth" =>
        bandwidthTable(summary.bandwidth, summary.bytes, limit)
      case "peak" =>
        countTable(name, summary.peaks, summary.total, limit, minCount)
      case "session" =>
        sessionTable(summary.sessions)
      case "errorrate" =>
        rateTable(summary.rates, limit)
      case _ =>
        errorTable(summary.errors, limit)
    }

  def buildTables(sections: Seq[String], summary: Summary, limit: Int, minCount: Int): Seq[Table] =
    sections.map(name => buildTable(name, summary, limit, minCount))
}
