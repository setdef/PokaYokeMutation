package logsum

import org.scalatest.funspec.AnyFunSpec
import Options.*
import Support.*

class OptionsSpec extends AnyFunSpec {
  describe("needValue") {
    it("returns a value and rejects a missing one") {
      assert(needValue("--top", Some("5")) == "5")
      throwsWith[UsageError]("--top needs a value") { needValue("--top", None) }
    }
  }

  describe("parseWholeNumber") {
    it("accepts a whole number at or above the least") {
      assert(parseWholeNumber("--depth", "0", 0) == 0)
      assert(parseWholeNumber("--depth", "7", 0) == 7)
      assert(parseWholeNumber("--top", "1", 1) == 1)
    }

    for (text <- Seq("", " ", "x", "1.5", "-1", "0", "Infinity")) {
      it(s"rejects \"$text\" when at least 1 is needed") {
        throwsWith[UsageError](s"--top must be a whole number of at least 1, not \"$text\"") { parseWholeNumber("--top", text, 1) }
      }
    }

    it("rejects a negative number when 0 is the least") {
      throwsIncluding("at least 0") { parseWholeNumber("--depth", "-1", 0) }
    }
  }

  describe("parseTop") {
    it("reads a count of rows") {
      assert(parseTop("25") == 25)
      throwsIncluding("--top must be") { parseTop("0") }
    }
  }

  describe("parseSections") {
    it("reads a list of known sections") {
      assert(parseSections("status,slow") == Seq("status", "slow"))
    }

    it("rejects an unknown section") {
      throwsWith[UsageError](s"unknown section \"nope\"; choose from ${SECTIONS.mkString(", ")}") { parseSections("status,nope") }
      intercept[UsageError] { parseSections("") }
    }

    it("knows every section") {
      assert(SECTIONS == Seq(
        "status", "class", "method", "path", "host", "agent", "hour", "latency", "slow", "large", "errors",
        "type", "referer", "bandwidth", "peak", "errorrate", "session", "os", "avgtime", "weekday",
      ))
    }
  }

  describe("parseChoice") {
    it("accepts a choice and rejects another") {
      assert(parseChoice("--format", "json", FORMATS) == "json")
      throwsWith[UsageError]("--format must be one of text, json, csv, markdown, not \"xml\"") { parseChoice("--format", "xml", FORMATS) }
    }
  }

  describe("defaultOptions") {
    it("prints everything, ten rows, as text, by the hour") {
      assert(defaultOptions() == Settings(
        file = "",
        sections = SECTIONS,
        top = 10,
        help = false,
        format = "text",
        bucket = "hour",
        methods = Seq.empty,
        statuses = Seq.empty,
        hosts = Seq.empty,
        pathPrefix = "",
        minSeconds = 0,
        normalize = false,
        noBots = false,
        depth = 0,
        minCount = 1,
        since = "",
        until = "",
      ))
      assert(DEFAULT_TOP == 10)
    }
  }

  describe("applyValueOption") {
    def apply(name: String, value: String): Settings = {
      val options = defaultOptions()
      applyValueOption(options, name, value)
      options
    }

    for ((name, value, field, expected) <- Seq[(String, String, Settings => Any, Any)](
      ("--top", "3", (options: Settings) => options.top, 3),
      ("-n", "3", (options: Settings) => options.top, 3),
      ("--sections", "path,host", (options: Settings) => options.sections, Seq("path", "host")),
      ("-s", "path", (options: Settings) => options.sections, Seq("path")),
      ("--format", "csv", (options: Settings) => options.format, "csv"),
      ("-f", "json", (options: Settings) => options.format, "json"),
      ("--bucket", "day", (options: Settings) => options.bucket, "day"),
      ("-b", "minute", (options: Settings) => options.bucket, "minute"),
      ("--method", "get,post", (options: Settings) => options.methods, Seq("GET", "POST")),
      ("--status", "404,5xx", (options: Settings) => options.statuses, Seq("404", "5xx")),
      ("--host", "A.example", (options: Settings) => options.hosts, Seq("a.example")),
      ("--slower-than", "1.5", (options: Settings) => options.minSeconds, 1.5),
      ("--depth", "2", (options: Settings) => options.depth, 2),
      ("--min-count", "4", (options: Settings) => options.minCount, 4),
      ("--path-prefix", "/api", (options: Settings) => options.pathPrefix, "/api"),
      ("--since", "2025-01-01", (options: Settings) => options.since, "2025-01-01"),
      ("--until", "2025-02-01", (options: Settings) => options.until, "2025-02-01"),
    )) {
      it(s"applies [\"$name\",\"$value\"]") {
        assert(field(apply(name, value)) == expected)
      }
    }

    it("rejects an unknown name") {
      throwsWith[UsageError]("unknown option \"--nope\"") { applyValueOption(defaultOptions(), "--nope", "1") }
    }

    it("lists every option that takes a value") {
      for (name <- VALUE_OPTIONS) {
        try {
          applyValueOption(defaultOptions(), name, "1")
        } catch {
          case error: UsageError => assert(!error.getMessage.contains("unknown option"))
        }
      }
      assert(VALUE_OPTIONS.length == 17)
    }
  }

  describe("applyArgument") {
    it("sets a flag and uses one argument") {
      val options = defaultOptions()
      assert(applyArgument(options, Seq("--help"), 0) == 1)
      assert(options.help == true)
      assert(applyArgument(options, Seq("-h"), 0) == 1)
      assert(applyArgument(options, Seq("--no-bots"), 0) == 1)
      assert(options.noBots == true)
      assert(applyArgument(options, Seq("--normalize"), 0) == 1)
      assert(options.normalize == true)
    }

    it("takes a value and uses two arguments") {
      val options = defaultOptions()
      assert(applyArgument(options, Seq("x", "--top", "4"), 1) == 2)
      assert(options.top == 4)
    }

    it("rejects an option with no value") {
      throwsWith[UsageError]("--top needs a value") { applyArgument(defaultOptions(), Seq("--top"), 0) }
    }

    it("takes the file name") {
      val options = defaultOptions()
      assert(applyArgument(options, Seq("a.log"), 0) == 1)
      assert(options.file == "a.log")
    }

    it("rejects a second file and an unknown option") {
      val options = defaultOptions().copy(file = "a.log")
      throwsWith[UsageError]("only one file may be given") { applyArgument(options, Seq("b.log"), 0) }
      throwsWith[UsageError]("unknown option \"-x\"") { applyArgument(defaultOptions(), Seq("-x"), 0) }
    }
  }

  describe("parseOptions") {
    it("reads a file name alone") {
      assert(parseOptions(Seq("a.log")) == defaultOptions().copy(file = "a.log"))
    }

    it("reads options before and after the file name") {
      val options = parseOptions(Seq("-n", "3", "a.log", "--format", "json", "--no-bots"))
      assert((options.file, options.top, options.format, options.noBots) == ("a.log", 3, "json", true))
    }

    it("lets the help flag stand alone") {
      assert(parseOptions(Seq("--help")).help == true)
    }

    it("rejects a missing file name") {
      throwsWith[UsageError]("no file given") { parseOptions(Seq.empty) }
      throwsWith[UsageError]("no file given") { parseOptions(Seq("-n", "3")) }
    }

    it("passes on the error of an option") {
      intercept[UsageError] { parseOptions(Seq("a.log", "--top", "x")) }
      throwsIncluding("unknown option \"--bogus\"") { parseOptions(Seq("a.log", "--bogus")) }
    }
  }

  describe("usage") {
    it("describes every option") {
      val text = usage()
      assert(text.startsWith("Usage: logsum [options] FILE\n\nOptions:\n") == true)
      for (flag <- Seq(
        "--sections", "--top", "--format", "--bucket", "--method", "--status", "--host",
        "--slower-than", "--depth", "--min-count", "--no-bots", "--normalize", "--path-prefix",
        "--since", "--until", "--help",
      )) {
        assert(text.contains(flag))
      }
      assert(text.contains(SECTIONS.mkString(", ")))
      assert(text.contains("(default: 10)"))
    }
  }
}
