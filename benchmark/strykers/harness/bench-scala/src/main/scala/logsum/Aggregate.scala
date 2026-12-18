package logsum

import Format.localeCompare

object Aggregate {
  def countBy(entries: Seq[LogEntry], keyOf: LogEntry => String): Seq[Count] = {
    val counts = scala.collection.mutable.LinkedHashMap.empty[String, Long]
    for (entry <- entries) {
      val key = keyOf(entry)
      counts(key) = counts.getOrElse(key, 0L) + 1
    }
    counts.map((key, count) => Count(key, count)).toSeq
  }

  // Function values, not methods: the summary passes them to sorts of lists that may hold one item, and a method
  // passed as a value is a statement of its own that such a sort never runs.
  val byCountThenKey: (Count, Count) => Long = (a, b) =>
    if (a.count != b.count) b.count - a.count else localeCompare(a.key, b.key)

  val byKey: (Count, Count) => Long = (a, b) => localeCompare(a.key, b.key)

  def bySlowest(a: LogEntry, b: LogEntry): Double = {
    if (a.seconds != b.seconds) {
      return b.seconds - a.seconds
    }
    a.lineNumber - b.lineNumber
  }

  def byLargest(a: LogEntry, b: LogEntry): Double = {
    if (a.bytes != b.bytes) {
      return (b.bytes - a.bytes).toDouble
    }
    a.lineNumber - b.lineNumber
  }

  def topEntries(entries: Seq[LogEntry], compare: (LogEntry, LogEntry) => Double, limit: Int): Seq[LogEntry] =
    Stats.stableSort(entries, compare).take(limit)

  def statusClass(entry: LogEntry): String = s"${entry.status / 100}xx"

  def isFailure(entry: LogEntry): Boolean = entry.status >= 500

  def sumBy(entries: Seq[LogEntry], keyOf: LogEntry => String): Seq[Count] = {
    val sums = scala.collection.mutable.LinkedHashMap.empty[String, Long]
    for (entry <- entries) {
      val key = keyOf(entry)
      sums(key) = sums.getOrElse(key, 0L) + entry.bytes
    }
    sums.map((key, count) => Count(key, count)).toSeq
  }

  def rateBy(entries: Seq[LogEntry], keyOf: LogEntry => String): Seq[Rate] = {
    val rates = scala.collection.mutable.LinkedHashMap.empty[String, Rate]
    for (entry <- entries) {
      val key = keyOf(entry)
      val rate = rates.getOrElse(key, Rate(key, 0, 0))
      rate.total += 1
      rate.failures += (if (isFailure(entry)) 1 else 0)
      rates(key) = rate
    }
    Stats.stableSort(rates.values.toSeq, (a, b) => localeCompare(a.key, b.key))
  }

  def timingBy(entries: Seq[LogEntry], keyOf: LogEntry => String): Seq[Timing] = {
    val groups = scala.collection.mutable.LinkedHashMap.empty[String, Seq[Double]]
    for (entry <- entries) {
      val key = keyOf(entry)
      groups(key) = groups.getOrElse(key, Seq.empty) :+ entry.seconds
    }
    val timings = groups.map((key, seconds) =>
      Timing(key = key, requests = seconds.length, mean = Stats.mean(seconds), max = seconds.max)
    ).toSeq
    Stats.stableSort(timings, (a, b) => if (a.mean != b.mean) b.mean - a.mean else localeCompare(a.key, b.key).toDouble)
  }

  def minuteLabel(entry: LogEntry): String = Timestamps.bucketLabel(entry.timestamp, "minute")

  def pathOf(entry: LogEntry, normalize: Boolean, depth: Int): String = {
    val path = if (normalize) Paths.normalizePath(entry.path) else entry.path
    Paths.limitDepth(path, depth)
  }

  def summarize(
      entries: Seq[LogEntry],
      errors: Seq[LineError],
      limit: Int,
      bucket: String,
      normalize: Boolean,
      depth: Int,
  ): Summary = {
    Summary(
      total = entries.length,
      bytes = Stats.sum(entries.map(entry => entry.bytes)),
      statuses = Stats.stableSort(countBy(entries, entry => entry.status.toString), byKey),
      classes = Stats.stableSort(countBy(entries, statusClass), byKey),
      methods = Stats.stableSort(countBy(entries, entry => entry.method), byCountThenKey),
      paths = Stats.stableSort(countBy(entries, entry => pathOf(entry, normalize, depth)), byCountThenKey),
      systems = Stats.stableSort(countBy(entries, entry => Agent.osFamily(entry.agent)), byCountThenKey),
      hosts = Stats.stableSort(countBy(entries, entry => entry.host), byCountThenKey),
      agents = Stats.stableSort(countBy(entries, entry => Agent.agentFamily(entry.agent)), byCountThenKey),
      buckets = Stats.stableSort(countBy(entries, entry => Timestamps.bucketLabel(entry.timestamp, bucket)), byKey),
      weekdays = Stats.stableSort(countBy(entries, entry => Timestamps.weekdayName(entry.timestamp)), byCountThenKey),
      kinds = Stats.stableSort(countBy(entries, entry => Paths.kindOf(entry.path)), byCountThenKey),
      referers = Stats.stableSort(countBy(entries, entry => Paths.refererHost(entry.referer)), byCountThenKey),
      bandwidth = Stats.stableSort(sumBy(entries, entry => pathOf(entry, normalize, depth)), byCountThenKey),
      peaks = Stats.stableSort(countBy(entries, minuteLabel), byCountThenKey),
      rates = rateBy(entries, entry => Timestamps.bucketLabel(entry.timestamp, bucket)),
      timings = timingBy(entries, entry => pathOf(entry, normalize, depth)),
      sessions = Stats.stableSort(Sessions.findSessions(entries), Sessions.longestFirst).take(limit),
      latency = Stats.latencyOf(entries.map(entry => entry.seconds)),
      slowest = topEntries(entries, bySlowest, limit),
      largest = topEntries(entries, byLargest, limit),
      errors = errors,
    )
  }
}
