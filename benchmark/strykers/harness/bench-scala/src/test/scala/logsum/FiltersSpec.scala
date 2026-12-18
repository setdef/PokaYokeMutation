package logsum

import org.scalatest.funspec.AnyFunSpec
import Filters.*
import Support.*

class FiltersSpec extends AnyFunSpec {
  private def filters(
      methods: Seq[String] = Seq.empty,
      statuses: Seq[String] = Seq.empty,
      hosts: Seq[String] = Seq.empty,
      pathPrefix: String = "",
      minSeconds: Double = 0,
      noBots: Boolean = false,
      since: Option[Timestamp] = None,
      until: Option[Timestamp] = None,
  ): FilterSet = FilterSet(methods, statuses, hosts, pathPrefix, minSeconds, noBots, since, until)

  describe("checkStatusPattern") {
    it("accepts a code or a class") {
      assert(checkStatusPattern("404") == "404")
      assert(checkStatusPattern("5xx") == "5xx")
      assert(checkStatusPattern("100") == "100")
      assert(checkStatusPattern("599") == "599")
    }

    for (text <- Seq("", "6xx", "0xx", "600", "99", "4x", "40x", "xx", "4XX", "4044", "a404", " 404")) {
      it(s"rejects \"$text\"") {
        throwsWith[UsageError](s"bad status \"$text\"; write 404 or 4xx") { checkStatusPattern(text) }
      }
    }
  }

  describe("list parsers") {
    it("splits statuses") {
      assert(parseStatusList("404,5xx") == Seq("404", "5xx"))
      intercept[UsageError] { parseStatusList("404,abc") }
    }

    it("upcases methods") {
      assert(parseMethodList("get,Post") == Seq("GET", "POST"))
    }

    it("lowercases hosts") {
      assert(parseHostList("A.example,10.0.0.1") == Seq("a.example", "10.0.0.1"))
    }
  }

  describe("parseMinSeconds") {
    it("reads a non-negative number") {
      assert(parseMinSeconds("0") == 0)
      assert(parseMinSeconds("1.5") == 1.5)
    }

    for (text <- Seq("", "  ", "-1", "x", "Infinity", "NaN")) {
      it(s"rejects \"$text\"") {
        throwsWith[UsageError](s"--slower-than must be a number of seconds, not \"$text\"") { parseMinSeconds(text) }
      }
    }
  }

  describe("matchesStatus") {
    it("matches everything when there are no patterns") {
      assert(matchesStatus(404, Seq.empty) == true)
    }

    it("matches a code exactly") {
      assert(matchesStatus(404, Seq("404")) == true)
      assert(matchesStatus(405, Seq("404")) == false)
      assert(matchesStatus(404, Seq("200", "404")) == true)
    }

    it("matches a class by its first digit") {
      assert(matchesStatus(503, Seq("5xx")) == true)
      assert(matchesStatus(403, Seq("5xx")) == false)
      assert(matchesStatus(200, Seq("5xx", "2xx")) == true)
    }
  }

  describe("matchesMethod, matchesHost, matchesPath, matchesSpeed, matchesAgent") {
    it("matches a method") {
      assert(matchesMethod("GET", Seq.empty) == true)
      assert(matchesMethod("GET", Seq("GET")) == true)
      assert(matchesMethod("GET", Seq("POST")) == false)
    }

    it("matches a host") {
      assert(matchesHost("a", Seq.empty) == true)
      assert(matchesHost("a", Seq("a", "b")) == true)
      assert(matchesHost("c", Seq("a", "b")) == false)
    }

    it("matches a path prefix") {
      assert(matchesPath("/api/x", "") == true)
      assert(matchesPath("/api/x", "/api") == true)
      assert(matchesPath("/x/api", "/api") == false)
    }

    it("matches a speed, ends included") {
      assert(matchesSpeed(1, 1) == true)
      assert(matchesSpeed(0.9, 1) == false)
      assert(matchesSpeed(2, 1) == true)
    }

    it("drops bots only when asked") {
      assert(matchesAgent("Googlebot", false) == true)
      assert(matchesAgent("Googlebot", true) == false)
      assert(matchesAgent("Chrome/1", true) == true)
    }
  }

  describe("matchesRange") {
    val e = entry()

    it("matches with no bounds") {
      assert(matchesRange(e, filters()) == true)
    }

    it("includes the since bound and excludes the until bound") {
      assert(matchesRange(e, filters(since = Some(stamp()))) == true)
      assert(matchesRange(e, filters(since = Some(stamp(second = 37)))) == false)
      assert(matchesRange(e, filters(until = Some(stamp()))) == false)
      assert(matchesRange(e, filters(until = Some(stamp(second = 37)))) == true)
    }

    it("checks both bounds together") {
      assert(matchesRange(e, filters(since = Some(stamp(hour = 13)), until = Some(stamp(hour = 14)))) == true)
      assert(matchesRange(e, filters(since = Some(stamp(hour = 10)), until = Some(stamp(hour = 11)))) == false)
    }
  }

  describe("buildFilters") {
    it("copies the options and leaves empty times as null") {
      assert(buildFilters(options().copy(methods = Seq("GET"), statuses = Seq("5xx"), hosts = Seq("h"), pathPrefix = "/a", minSeconds = 2, noBots = true)) == FilterSet(
        methods = Seq("GET"),
        statuses = Seq("5xx"),
        hosts = Seq("h"),
        pathPrefix = "/a",
        minSeconds = 2,
        noBots = true,
        since = None,
        until = None,
      ))
    }

    it("parses the times") {
      val built = buildFilters(options().copy(since = "2025-10-10", until = "2025-10-11T01:02:03"))
      assert(built.since == Some(stamp(hour = 0, minute = 0, second = 0)))
      assert(built.until == Some(stamp(day = 11, hour = 1, minute = 2, second = 3)))
    }

    it("rejects a bad time") {
      intercept[UsageError] { buildFilters(options().copy(since = "soon")) }
      intercept[UsageError] { buildFilters(options().copy(until = "soon")) }
    }
  }

  describe("matches and applyFilters") {
    it("requires every filter to match") {
      val e = entry(method = "GET", status = 500, host = "h", path = "/api/x", seconds = 2, agent = "Chrome/1")
      val all = filters(methods = Seq("GET"), statuses = Seq("5xx"), hosts = Seq("h"), pathPrefix = "/api", minSeconds = 1, noBots = true, since = Some(stamp(hour = 0)))
      assert(matches(e, all) == true)
      assert(matches(e, all.copy(methods = Seq("POST"))) == false)
      assert(matches(e, all.copy(statuses = Seq("4xx"))) == false)
      assert(matches(e, all.copy(hosts = Seq("x"))) == false)
      assert(matches(e, all.copy(pathPrefix = "/x")) == false)
      assert(matches(e, all.copy(minSeconds = 3)) == false)
      assert(matches(e.copy(agent = "bot"), all) == false)
      assert(matches(e, all.copy(since = Some(stamp(hour = 14)))) == false)
    }

    it("keeps the matching entries in order") {
      val entries = Seq(entry(lineNumber = 1, status = 200), entry(lineNumber = 2, status = 500), entry(lineNumber = 3, status = 502))
      assert(applyFilters(entries, filters(statuses = Seq("5xx"))).map(e => e.lineNumber) == Seq(2, 3))
    }
  }
}
