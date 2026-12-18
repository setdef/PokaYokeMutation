package logsum

import org.scalatest.funspec.AnyFunSpec
import Tables.*
import Support.*

class TablesSpec extends AnyFunSpec {
  private val counts = Seq(
    Count("a", 6),
    Count("b", 3),
    Count("c", 1),
  )

  describe("countTable") {
    it("lists keys, counts, shares, and a chart") {
      assert(countTable("path", counts, 10, 10, 1) == Table(
        name = "path",
        title = "Requests by path",
        headers = Seq("key", "requests", "share", "chart"),
        rows = Seq(
          Seq("a", "6", "60.0%", "####################"),
          Seq("b", "3", "30.0%", "##########"),
          Seq("c", "1", "10.0%", "###"),
        ),
      ))
    }

    it("shows only the first rows up to the limit") {
      assert(countTable("path", counts, 10, 2, 1).rows.map(r => r(0)) == Seq("a", "b"))
    }

    it("hides rows below the minimum count, before the limit") {
      assert(countTable("path", counts, 10, 5, 3).rows.map(r => r(0)) == Seq("a", "b"))
      assert(countTable("path", counts, 10, 1, 3).rows.map(r => r(0)) == Seq("a"))
    }

    it("scales the chart to the rows shown") {
      assert(countTable("path", counts, 10, 5, 1).rows.lift(2).map(_(3)) == Some("###"))
      assert(countTable("path", Seq(Count("x", 1)), 1, 5, 1).rows.lift(0).map(_(3)) == Some("#" * 20))
    }

    it("handles no rows") {
      assert(countTable("path", Seq.empty, 0, 5, 1).rows == Seq.empty)
    }
  }

  describe("statusTable") {
    it("adds the text of each status") {
      val table = statusTable(Seq(Count("404", 1), Count("418", 1)), 2, 5, 1)
      assert(table.name == "status")
      assert(table.rows.map(r => r(0)) == Seq("404 Not Found", "418"))
    }
  }

  describe("requestText") {
    it("joins method and path") {
      assert(requestText(entry(method = "POST", path = "/x")) == "POST /x")
    }
  }

  describe("slowTable and largeTable") {
    val entries = Seq(entry(lineNumber = 4, seconds = 2.5, bytes = 2048, status = 500, method = "POST", path = "/x"))

    it("lists the slow requests") {
      assert(slowTable(entries) == Table(
        name = "slow",
        title = "Slowest requests",
        headers = Seq("line", "time", "request", "status"),
        rows = Seq(Seq("4", "2.50 s", "POST /x", "500")),
      ))
    }

    it("lists the large responses") {
      assert(largeTable(entries) == Table(
        name = "large",
        title = "Largest responses",
        headers = Seq("line", "size", "request", "status"),
        rows = Seq(Seq("4", "2.0 KiB", "POST /x", "500")),
      ))
    }
  }

  describe("latencyTable") {
    it("lists each statistic") {
      val table = latencyTable(latency(min = 0.001, mean = 0.1, p50 = 0.2, p90 = 0.5, p99 = 1, max = 2))
      assert(table.name == "latency")
      assert(table.title == "Response time")
      assert(table.headers == Seq("statistic", "time"))
      assert(table.rows == Seq(
        Seq("min", "1 ms"),
        Seq("mean", "100 ms"),
        Seq("p50", "200 ms"),
        Seq("p90", "500 ms"),
        Seq("p99", "1.00 s"),
        Seq("max", "2.00 s"),
      ))
    }
  }

  describe("errorTable") {
    it("lists the first problems up to the limit") {
      val errors = Seq(
        LineError(3, "one"),
        LineError(5, "two"),
      )
      assert(errorTable(errors, 1) == Table(
        name = "errors",
        title = "Lines that did not parse",
        headers = Seq("line", "problem"),
        rows = Seq(Seq("3", "one")),
      ))
      assert(errorTable(errors, 5).rows.length == 2)
    }
  }

  describe("bandwidthTable") {
    it("shows bytes and their share of the total") {
      assert(bandwidthTable(Seq(Count("/a", 1536), Count("/b", 512)), 2048, 1) == Table(
        name = "bandwidth",
        title = "Bytes sent by path",
        headers = Seq("key", "bytes", "share"),
        rows = Seq(Seq("/a", "1.5 KiB", "75.0%")),
      ))
    }
  }

  describe("rateTable") {
    it("shows requests, failures, and the failure rate") {
      assert(rateTable(Seq(Rate("k", 4, 1), Rate("l", 1, 0)), 1) == Table(
        name = "errorrate",
        title = "Server errors by time",
        headers = Seq("key", "requests", "failures", "rate"),
        rows = Seq(Seq("k", "4", "1", "25.0%")),
      ))
    }
  }

  describe("timingTable") {
    it("shows the mean and maximum time") {
      assert(timingTable(Seq(Timing("/a", 2, 0.5, 1), Timing("/b", 1, 0, 0)), 1) == Table(
        name = "avgtime",
        title = "Slowest paths on average",
        headers = Seq("key", "requests", "mean", "max"),
        rows = Seq(Seq("/a", "2", "500 ms", "1.00 s")),
      ))
    }
  }

  describe("sessionTable") {
    it("shows host, requests, start, and length") {
      val sessions = Seq(Session(host = "h", requests = 3, first = stamp(), start = 100, end = 3761))
      assert(sessionTable(sessions) == Table(
        name = "session",
        title = "Longest sessions",
        headers = Seq("host", "requests", "started", "length"),
        rows = Seq(Seq("h", "3", "2025-10-10 13:55", "1h 01m 01s")),
      ))
    }
  }

  describe("buildTable") {
    val full = summary(
      total = 4,
      bytes = 100,
      statuses = Seq(Count("200", 4)),
      classes = Seq(Count("2xx", 4)),
      methods = Seq(Count("GET", 4)),
      paths = Seq(Count("/p", 4)),
      hosts = Seq(Count("h", 4)),
      agents = Seq(Count("Chrome", 4)),
      systems = Seq(Count("Linux", 4)),
      buckets = Seq(Count("b", 4)),
      weekdays = Seq(Count("Fri", 4)),
      kinds = Seq(Count("page", 4)),
      referers = Seq(Count("direct", 4)),
      bandwidth = Seq(Count("/p", 100)),
      peaks = Seq(Count("m", 4)),
      rates = Seq(Rate("r", 4, 0)),
      sessions = Seq(Session(host = "h", requests = 4, first = stamp(), start = 0, end = 0)),
      timings = Seq(Timing("/p", 4, 1, 1)),
      latency = latency(count = 4),
      slowest = Seq(entry()),
      largest = Seq(entry()),
      errors = Seq(LineError(1, "m")),
    )

    it("builds a table for every section, from the right data") {
      def firstCell(name: String) = buildTable(name, full, 5, 1).rows.lift(0).map(_(0))
      assert(firstCell("status") == Some("200 OK"))
      assert(firstCell("class") == Some("2xx"))
      assert(firstCell("method") == Some("GET"))
      assert(firstCell("path") == Some("/p"))
      assert(firstCell("host") == Some("h"))
      assert(firstCell("agent") == Some("Chrome"))
      assert(firstCell("os") == Some("Linux"))
      assert(firstCell("hour") == Some("b"))
      assert(firstCell("weekday") == Some("Fri"))
      assert(firstCell("type") == Some("page"))
      assert(firstCell("referer") == Some("direct"))
      assert(firstCell("bandwidth") == Some("/p"))
      assert(firstCell("peak") == Some("m"))
      assert(firstCell("errorrate") == Some("r"))
      assert(firstCell("session") == Some("h"))
      assert(firstCell("avgtime") == Some("/p"))
      assert(firstCell("latency") == Some("min"))
      assert(firstCell("slow") == Some("1"))
      assert(firstCell("large") == Some("1"))
      assert(firstCell("errors") == Some("1"))
    }

    it("names each table after its section and gives it a title") {
      for (name <- Options.SECTIONS) {
        val table = buildTable(name, full, 5, 1)
        assert(table.name == name)
        assert(table.title == TITLES(name))
      }
    }

    it("builds tables in the order asked") {
      assert(buildTables(Seq("errors", "status"), full, 5, 1).map(t => t.name) == Seq("errors", "status"))
      assert(buildTables(Seq.empty, full, 5, 1) == Seq.empty)
    }

    it("passes the limit and minimum on") {
      val wide = summary(total = 3, paths = Seq(Count("a", 2), Count("b", 1)))
      assert(buildTables(Seq("path"), wide, 1, 1).lift(0).map(_.rows.length) == Some(1))
      assert(buildTables(Seq("path"), wide, 5, 2).lift(0).map(_.rows.length) == Some(1))
    }
  }
}
