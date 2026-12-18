package logsum

import org.scalatest.funspec.AnyFunSpec
import Parser.*
import Support.*

class ParserSpec extends AnyFunSpec {
  describe("isIpv4") {
    it("recognizes four dotted numbers") {
      assert(isIpv4("10.0.0.1") == true)
      assert(isIpv4("10.0.0") == false)
      assert(isIpv4("example.com") == false)
    }
  }

  describe("parseHost") {
    it("returns an IPv4 address unchanged") {
      assert(parseHost("203.0.113.5") == "203.0.113.5")
      assert(parseHost("255.255.255.255") == "255.255.255.255")
    }

    for (text <- Seq("256.0.0.1", "1.256.0.1", "1.1.256.1", "1.1.1.256")) {
      it(s"rejects the address $text") {
        throwsWith[LogParseError](s"bad address \"$text\"") { parseHost(text) }
      }
    }

    it("lowercases a host name") {
      assert(parseHost("Web-1.Example.COM") == "web-1.example.com")
      assert(parseHost("a") == "a")
    }

    for (text <- Seq("-bad", "bad-", "ba_d", "ba d", ".x", "x.")) {
      it(s"rejects the host \"$text\"") {
        throwsWith[LogParseError](s"bad host \"$text\"") { parseHost(text) }
      }
    }
  }

  describe("dashToEmpty") {
    it("turns a lone dash into an empty string") {
      assert(dashToEmpty("-") == "")
      assert(dashToEmpty("alice") == "alice")
      assert(dashToEmpty("--") == "--")
    }
  }

  describe("parseStatus") {
    it("accepts 100 through 599") {
      assert(parseStatus("100") == 100)
      assert(parseStatus("404") == 404)
      assert(parseStatus("599") == 599)
    }

    it("rejects 099 and 600") {
      throwsWith[LogParseError]("status 99 is outside 100 to 599") { parseStatus("099") }
      throwsWith[LogParseError]("status 600 is outside 100 to 599") { parseStatus("600") }
    }
  }

  describe("parseBytes") {
    it("reads a count and treats a dash as zero") {
      assert(parseBytes("2326") == 2326)
      assert(parseBytes("0") == 0)
      assert(parseBytes("-") == 0)
    }
  }

  describe("stripQuery") {
    it("cuts the path at the question mark") {
      assert(stripQuery("/a?b=1") == "/a")
      assert(stripQuery("/a") == "/a")
      assert(stripQuery("/?x") == "/")
    }
  }

  describe("parseRequest") {
    it("splits method, path, and protocol") {
      assert(parseRequest("GET /a/b?c=1 HTTP/1.1") == Request(method = "GET", path = "/a/b", protocol = "HTTP/1.1"))
      assert(parseRequest("OPTIONS * HTTP/2") == Request(method = "OPTIONS", path = "*", protocol = "HTTP/2"))
    }

    it("accepts every known method") {
      for (method <- METHODS) {
        assert(parseRequest(s"$method / HTTP/1.0").method == method)
      }
    }

    it("rejects text that is not a request") {
      throwsWith[LogParseError]("bad request \"-\"") { parseRequest("-") }
      intercept[LogParseError] { parseRequest("get / HTTP/1.1") }
      intercept[LogParseError] { parseRequest("GET / HTTP/1.1 extra") }
    }

    it("rejects an unknown method") {
      throwsWith[LogParseError]("unknown method \"BREW\"") { parseRequest("BREW / HTTP/1.1") }
    }

    it("rejects a path that does not start with a slash") {
      throwsWith[LogParseError]("bad path \"index.html\"") { parseRequest("GET index.html HTTP/1.1") }
    }
  }

  describe("parseLine") {
    it("parses a whole line") {
      assert(parseLine(logLine(), 7) == LogEntry(
        lineNumber = 7,
        host = "203.0.113.5",
        user = "alice",
        timestamp = stamp(),
        method = "GET",
        path = "/index.html",
        protocol = "HTTP/1.1",
        status = 200,
        bytes = 2326,
        referer = "https://Example.com/start",
        agent = "Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Safari/537.36",
        seconds = 0.123,
      ))
    }

    it("turns dashes into empty fields") {
      val parsed = parseLine(logLine(user = "-", bytes = "-", referer = "-", agent = "-"), 1)
      assert((parsed.user, parsed.bytes, parsed.referer, parsed.agent) == ("", 0L, "", ""))
    }

    it("reads a whole number of seconds") {
      assert(parseLine(logLine(seconds = "2"), 1).seconds == 2)
    }

    it("rejects a line in another format") {
      throwsWith[LogParseError]("line does not match the access-log format") { parseLine("hello", 1) }
      intercept[LogParseError] { parseLine(logLine(seconds = "fast"), 1) }
      intercept[LogParseError] { parseLine(logLine(status = "20"), 1) }
      intercept[LogParseError] { parseLine(logLine() + " extra", 1) }
    }

    it("passes on the error of a field") {
      throwsIncluding("bad address \"300.1.1.1\"") { parseLine(logLine(host = "300.1.1.1"), 1) }
      throwsIncluding("unknown month") { parseLine(logLine(time = "10/Foo/2025:13:55:36 +0000"), 1) }
      throwsIncluding("unknown method") { parseLine(logLine(request = "BREW / HTTP/1.1"), 1) }
      throwsIncluding("status 999") { parseLine(logLine(status = "999"), 1) }
    }
  }

  describe("isBlank and isComment") {
    it("finds blank lines") {
      assert(isBlank("") == true)
      assert(isBlank("  \t") == true)
      assert(isBlank(" x ") == false)
    }

    it("finds comment lines") {
      assert(isComment("# note") == true)
      assert(isComment(" # note") == false)
    }
  }

  describe("parseLines") {
    it("collects entries and errors, numbering lines from 1") {
      val result = parseLines(Seq(logLine(), "", "# comment", "garbage", logLine(status = "404")))
      assert(result.entries.map(e => (e.lineNumber, e.status)) == Seq(
        (1, 200),
        (5, 404),
      ))
      assert(result.errors == Seq(LineError(4, "line does not match the access-log format")))
    }

    it("passes on an error that is not a parse error") {
      val parse = (_: String, _: Int) => throw new IllegalStateException("boom")
      throwsIncluding("boom") { parseLines(Seq(logLine()), parse) }
    }

    it("returns nothing for no lines") {
      assert(parseLines(Seq.empty) == Parsed(Seq.empty, Seq.empty))
    }
  }
}
