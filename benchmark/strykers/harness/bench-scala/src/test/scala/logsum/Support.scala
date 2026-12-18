package logsum

import org.scalatest.Assertions.*
import scala.reflect.ClassTag

object Support {
  def stamp(
      year: Int = 2025,
      month: Int = 10,
      day: Int = 10,
      hour: Int = 13,
      minute: Int = 55,
      second: Int = 36,
  ): Timestamp = Timestamp(year, month, day, hour, minute, second)

  def entry(
      lineNumber: Int = 1,
      host: String = "203.0.113.5",
      user: String = "",
      timestamp: Timestamp = stamp(),
      method: String = "GET",
      path: String = "/index.html",
      protocol: String = "HTTP/1.1",
      status: Int = 200,
      bytes: Long = 1000,
      referer: String = "",
      agent: String = "",
      seconds: Double = 0.1,
  ): LogEntry = LogEntry(lineNumber, host, user, timestamp, method, path, protocol, status, bytes, referer, agent, seconds)

  def logLine(
      host: String = "203.0.113.5",
      ident: String = "-",
      user: String = "alice",
      time: String = "10/Oct/2025:13:55:36 +0000",
      request: String = "GET /index.html?x=1 HTTP/1.1",
      status: String = "200",
      bytes: String = "2326",
      referer: String = "https://Example.com/start",
      agent: String = "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
      seconds: String = "0.123",
  ): String =
    s"""$host $ident $user [$time] "$request" $status $bytes "$referer" "$agent" $seconds"""

  def options(): Settings = Options.defaultOptions().copy(file = "access.log")

  def latency(
      count: Int = 0,
      min: Double = 0,
      mean: Double = 0,
      p50: Double = 0,
      p90: Double = 0,
      p99: Double = 0,
      max: Double = 0,
  ): Latency = Latency(count, min, mean, p50, p90, p99, max)

  def summary(
      total: Int = 0,
      bytes: Long = 0,
      statuses: Seq[Count] = Seq.empty,
      classes: Seq[Count] = Seq.empty,
      methods: Seq[Count] = Seq.empty,
      paths: Seq[Count] = Seq.empty,
      hosts: Seq[Count] = Seq.empty,
      agents: Seq[Count] = Seq.empty,
      systems: Seq[Count] = Seq.empty,
      buckets: Seq[Count] = Seq.empty,
      weekdays: Seq[Count] = Seq.empty,
      kinds: Seq[Count] = Seq.empty,
      referers: Seq[Count] = Seq.empty,
      bandwidth: Seq[Count] = Seq.empty,
      peaks: Seq[Count] = Seq.empty,
      rates: Seq[Rate] = Seq.empty,
      sessions: Seq[Session] = Seq.empty,
      timings: Seq[Timing] = Seq.empty,
      latency: Latency = latency(),
      slowest: Seq[LogEntry] = Seq.empty,
      largest: Seq[LogEntry] = Seq.empty,
      errors: Seq[LineError] = Seq.empty,
  ): Summary =
    Summary(total, bytes, statuses, classes, methods, paths, hosts, agents, systems, buckets, kinds, weekdays, referers,
      bandwidth, peaks, rates, sessions, timings, latency, slowest, largest, errors)

  def throwsWith[T <: Throwable: ClassTag](message: String)(block: => Any): Unit = {
    val error = intercept[T](block)
    assert(error.getMessage == message)
  }

  def throwsIncluding(text: String)(block: => Any): Unit = {
    val error = intercept[Throwable](block)
    assert(error.getMessage.contains(text))
  }
}
