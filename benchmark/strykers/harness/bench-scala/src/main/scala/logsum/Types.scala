package logsum

final case class Timestamp(year: Int, month: Int, day: Int, hour: Int, minute: Int, second: Int)

final case class LogEntry(
    lineNumber: Int,
    host: String,
    user: String,
    timestamp: Timestamp,
    method: String,
    path: String,
    protocol: String,
    status: Int,
    bytes: Long,
    referer: String,
    agent: String,
    seconds: Double,
)

final case class LineError(lineNumber: Int, message: String)

final case class FilterSet(
    methods: Seq[String],
    statuses: Seq[String],
    hosts: Seq[String],
    pathPrefix: String,
    minSeconds: Double,
    noBots: Boolean,
    since: Option[Timestamp],
    until: Option[Timestamp],
)

final case class Settings(
    var file: String,
    var sections: Seq[String],
    var top: Int,
    var help: Boolean,
    var format: String,
    var bucket: String,
    var methods: Seq[String],
    var statuses: Seq[String],
    var hosts: Seq[String],
    var pathPrefix: String,
    var minSeconds: Double,
    var normalize: Boolean,
    var noBots: Boolean,
    var depth: Int,
    var minCount: Int,
    var since: String,
    var until: String,
)

final case class Count(key: String, count: Long)

final case class Rate(key: String, var total: Int, var failures: Int)

final case class Timing(key: String, requests: Int, mean: Double, max: Double)

final case class Session(host: String, var requests: Int, first: Timestamp, start: Long, var end: Long)

final case class Latency(count: Int, min: Double, mean: Double, p50: Double, p90: Double, p99: Double, max: Double)

final case class Summary(
    total: Int,
    bytes: Long,
    statuses: Seq[Count],
    classes: Seq[Count],
    methods: Seq[Count],
    paths: Seq[Count],
    hosts: Seq[Count],
    agents: Seq[Count],
    systems: Seq[Count],
    buckets: Seq[Count],
    kinds: Seq[Count],
    weekdays: Seq[Count],
    referers: Seq[Count],
    bandwidth: Seq[Count],
    peaks: Seq[Count],
    rates: Seq[Rate],
    sessions: Seq[Session],
    timings: Seq[Timing],
    latency: Latency,
    slowest: Seq[LogEntry],
    largest: Seq[LogEntry],
    errors: Seq[LineError],
)

final case class Table(name: String, title: String, headers: Seq[String], rows: Seq[Seq[String]])

final case class Request(method: String, path: String, protocol: String)

final case class Parsed(entries: Seq[LogEntry], errors: Seq[LineError])
