package logsum

import org.scalatest.funspec.AnyFunSpec
import Aggregate.*
import Support.*

class AggregateSpec extends AnyFunSpec {
  describe("countBy") {
    it("counts entries by key, in order of first appearance") {
      assert(countBy(Seq(entry(path = "/b"), entry(path = "/a"), entry(path = "/b")), e => e.path) == Seq(
        Count("/b", 2),
        Count("/a", 1),
      ))
    }

    it("returns nothing for no entries") {
      assert(countBy(Seq.empty, e => e.path) == Seq.empty)
    }
  }

  describe("sorting") {
    it("sorts counts by count, then key") {
      val counts = Seq(
        Count("b", 1),
        Count("a", 1),
        Count("c", 3),
      )
      assert(counts.sortWith(byCountThenKey(_, _) < 0).map(c => c.key) == Seq("c", "a", "b"))
    }

    it("sorts counts by key") {
      assert(byKey(Count("a", 9), Count("b", 1)) < 0)
      assert(byKey(Count("b", 1), Count("a", 9)) > 0)
      assert(byKey(Count("a", 1), Count("a", 2)) == 0)
    }

    it("sorts entries by seconds, slowest first, then by line") {
      val a = entry(lineNumber = 1, seconds = 1)
      val b = entry(lineNumber = 2, seconds = 2)
      val c = entry(lineNumber = 3, seconds = 2)
      assert(Seq(a, c, b).sortWith(bySlowest(_, _) < 0).map(e => e.lineNumber) == Seq(2, 3, 1))
    }

    it("sorts entries by bytes, largest first, then by line") {
      val a = entry(lineNumber = 1, bytes = 1)
      val b = entry(lineNumber = 2, bytes = 2)
      val c = entry(lineNumber = 3, bytes = 2)
      assert(Seq(a, c, b).sortWith(byLargest(_, _) < 0).map(e => e.lineNumber) == Seq(2, 3, 1))
    }
  }

  describe("topEntries") {
    it("returns a limited, sorted copy") {
      val entries = Seq(entry(lineNumber = 1, seconds = 1), entry(lineNumber = 2, seconds = 3), entry(lineNumber = 3, seconds = 2))
      assert(topEntries(entries, bySlowest, 2).map(e => e.lineNumber) == Seq(2, 3))
      assert(entries.map(e => e.lineNumber) == Seq(1, 2, 3))
    }
  }

  describe("small helpers") {
    it("names the status class") {
      assert(statusClass(entry(status = 404)) == "4xx")
      assert(statusClass(entry(status = 200)) == "2xx")
      assert(statusClass(entry(status = 599)) == "5xx")
    }

    it("calls 500 and above a failure") {
      assert(isFailure(entry(status = 500)) == true)
      assert(isFailure(entry(status = 499)) == false)
    }

    it("labels the minute") {
      assert(minuteLabel(entry()) == "2025-10-10 13:55")
    }

    it("normalizes and limits a path on request") {
      val e = entry(path = "/users/42/edit")
      assert(pathOf(e, false, 0) == "/users/42/edit")
      assert(pathOf(e, true, 0) == "/users/:id/edit")
      assert(pathOf(e, false, 1) == "/users/*")
      assert(pathOf(e, true, 2) == "/users/:id/*")
    }
  }

  describe("sumBy") {
    it("adds bytes by key") {
      val entries = Seq(entry(path = "/a", bytes = 5), entry(path = "/b", bytes = 1), entry(path = "/a", bytes = 7))
      assert(sumBy(entries, e => e.path) == Seq(
        Count("/a", 12),
        Count("/b", 1),
      ))
    }
  }

  describe("rateBy") {
    it("counts requests and server errors by key, sorted by key") {
      val entries = Seq(
        entry(path = "/b", status = 500),
        entry(path = "/a", status = 200),
        entry(path = "/b", status = 404),
        entry(path = "/b", status = 503),
      )
      assert(rateBy(entries, e => e.path) == Seq(
        Rate("/a", 1, 0),
        Rate("/b", 3, 2),
      ))
    }
  }

  describe("timingBy") {
    it("gives the mean and maximum, slowest mean first") {
      val entries = Seq(
        entry(path = "/a", seconds = 1),
        entry(path = "/b", seconds = 4),
        entry(path = "/a", seconds = 3),
        entry(path = "/c", seconds = 2),
      )
      assert(timingBy(entries, e => e.path) == Seq(
        Timing("/b", 1, 4, 4),
        Timing("/a", 2, 2, 3),
        Timing("/c", 1, 2, 2),
      ))
    }
  }

  describe("summarize") {
    val entries = Seq(
      entry(lineNumber = 1, path = "/a", status = 200, bytes = 100, seconds = 0.5, method = "GET", host = "h1", agent = "Googlebot", referer = "https://x.example/p", timestamp = stamp(hour = 9)),
      entry(lineNumber = 2, path = "/a", status = 500, bytes = 300, seconds = 2, method = "POST", host = "h2", agent = "Mozilla/5.0 (Windows NT 10.0) Chrome/1", timestamp = stamp(hour = 10)),
      entry(lineNumber = 3, path = "/u/7/x", status = 404, bytes = 50, seconds = 1, method = "GET", host = "h1", timestamp = stamp(hour = 10)),
    )
    val errors = Seq(LineError(9, "bad"))

    it("summarizes the entries") {
      val result = summarize(entries, errors, 2, "hour", false, 0)
      assert(result.total == 3)
      assert(result.bytes == 450)
      assert(result.statuses == Seq(
        Count("200", 1),
        Count("404", 1),
        Count("500", 1),
      ))
      assert(result.classes.map(c => c.key) == Seq("2xx", "4xx", "5xx"))
      assert(result.methods == Seq(
        Count("GET", 2),
        Count("POST", 1),
      ))
      assert(result.paths == Seq(
        Count("/a", 2),
        Count("/u/7/x", 1),
      ))
      assert(result.hosts == Seq(
        Count("h1", 2),
        Count("h2", 1),
      ))
      assert(result.agents == Seq(
        Count("bot", 1),
        Count("Chrome", 1),
        Count("none", 1),
      ))
      assert(result.systems == Seq(
        Count("unknown", 2),
        Count("Windows", 1),
      ))
      assert(result.buckets == Seq(
        Count("2025-10-10 09:00", 1),
        Count("2025-10-10 10:00", 2),
      ))
      assert(result.weekdays == Seq(Count("Fri", 3)))
      assert(result.kinds == Seq(
        Count("other", 3),
      ))
      assert(result.referers == Seq(
        Count("direct", 2),
        Count("x.example", 1),
      ))
      assert(result.bandwidth == Seq(
        Count("/a", 400),
        Count("/u/7/x", 50),
      ))
      assert(result.peaks.map(p => p.count) == Seq(2, 1))
      assert(result.rates == Seq(
        Rate("2025-10-10 09:00", 1, 0),
        Rate("2025-10-10 10:00", 2, 1),
      ))
      assert(result.sessions.map(s => (s.host, s.requests)) == Seq(("h1", 1), ("h1", 1)))
      assert(result.timings.map(t => t.key) == Seq("/a", "/u/7/x"))
      assert(result.latency.count == 3)
      assert(result.slowest.map(e => e.lineNumber) == Seq(2, 3))
      assert(result.largest.map(e => e.lineNumber) == Seq(2, 1))
      assert(result.errors eq errors)
    }

    it("normalizes paths, limits their depth, and buckets by the given unit") {
      val result = summarize(entries, Seq.empty, 5, "day", true, 2)
      assert(result.paths == Seq(
        Count("/a", 2),
        Count("/u/:id/*", 1),
      ))
      assert(result.bandwidth.map(b => b.key) == Seq("/a", "/u/:id/*"))
      assert(result.timings.map(t => t.key) == Seq("/a", "/u/:id/*"))
      assert(result.buckets == Seq(Count("2025-10-10", 3)))
      assert(result.rates.map(r => r.key) == Seq("2025-10-10"))
    }

    it("summarizes nothing") {
      val result = summarize(Seq.empty, Seq.empty, 5, "hour", false, 0)
      assert(result.total == 0)
      assert(result.bytes == 0)
      assert(result.latency.count == 0)
      assert(result.slowest == Seq.empty)
    }
  }
}
