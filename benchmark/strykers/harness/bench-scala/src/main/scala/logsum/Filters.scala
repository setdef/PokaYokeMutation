package logsum

import java.util.Locale

object Filters {
  private val STATUS_PATTERN = """^[1-5](\d{2}|xx)\z""".r

  def checkStatusPattern(pattern: String): String = {
    if (!STATUS_PATTERN.matches(pattern)) {
      throw new UsageError(s"bad status \"$pattern\"; write 404 or 4xx")
    }
    pattern
  }

  def parseStatusList(text: String): Seq[String] = text.split(",", -1).toSeq.map(checkStatusPattern)

  def parseMethodList(text: String): Seq[String] = text.split(",", -1).toSeq.map(name => name.toUpperCase(Locale.ROOT))

  def parseHostList(text: String): Seq[String] = text.split(",", -1).toSeq.map(name => name.toLowerCase(Locale.ROOT))

  def parseMinSeconds(text: String): Double = {
    val seconds = text.strip.toDoubleOption
    if (text.strip == "" || seconds.isEmpty || !seconds.get.isFinite || seconds.get < 0) {
      throw new UsageError(s"--slower-than must be a number of seconds, not \"$text\"")
    }
    seconds.get
  }

  def matchesStatus(status: Int, patterns: Seq[String]): Boolean = {
    if (patterns.isEmpty) {
      return true
    }
    val text = status.toString
    patterns.exists(pattern => {
      if (pattern.endsWith("xx")) {
        text(0) == pattern(0)
      } else {
        text == pattern
      }
    })
  }

  def matchesMethod(method: String, methods: Seq[String]): Boolean = methods.isEmpty || methods.contains(method)

  def matchesHost(host: String, hosts: Seq[String]): Boolean = hosts.isEmpty || hosts.contains(host)

  def matchesSpeed(seconds: Double, minSeconds: Double): Boolean = seconds >= minSeconds

  def matchesAgent(agent: String, noBots: Boolean): Boolean = !noBots || Agent.agentFamily(agent) != "bot"

  def matchesPath(path: String, prefix: String): Boolean = path.startsWith(prefix)

  def matchesRange(entry: LogEntry, filters: FilterSet): Boolean = {
    if (filters.since.isDefined && Timestamps.compareTimestamps(entry.timestamp, filters.since.get) < 0) {
      return false
    }
    if (filters.until.isDefined && Timestamps.compareTimestamps(entry.timestamp, filters.until.get) >= 0) {
      return false
    }
    true
  }

  def buildFilters(options: Settings): FilterSet =
    FilterSet(
      methods = options.methods,
      statuses = options.statuses,
      hosts = options.hosts,
      pathPrefix = options.pathPrefix,
      minSeconds = options.minSeconds,
      noBots = options.noBots,
      since = if (options.since == "") None else Some(Timestamps.parseBoundary(options.since)),
      until = if (options.until == "") None else Some(Timestamps.parseBoundary(options.until)),
    )

  def matches(entry: LogEntry, filters: FilterSet): Boolean =
    matchesMethod(entry.method, filters.methods) &&
      matchesStatus(entry.status, filters.statuses) &&
      matchesHost(entry.host, filters.hosts) &&
      matchesPath(entry.path, filters.pathPrefix) &&
      matchesSpeed(entry.seconds, filters.minSeconds) &&
      matchesAgent(entry.agent, filters.noBots) &&
      matchesRange(entry, filters)

  def applyFilters(entries: Seq[LogEntry], filters: FilterSet): Seq[LogEntry] = entries.filter(entry => matches(entry, filters))
}
