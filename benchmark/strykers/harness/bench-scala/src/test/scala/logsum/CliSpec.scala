package logsum

import java.io.{ByteArrayOutputStream, IOException, PrintStream}
import java.nio.file.{AccessDeniedException, NoSuchFileException}
import org.scalatest.funspec.AnyFunSpec
import scala.collection.mutable.ArrayBuffer
import Cli.*
import Support.*

class CliSpec extends AnyFunSpec {
  final class Fake(files: Map[String, String]) {
    val out: ArrayBuffer[String] = ArrayBuffer.empty
    val err: ArrayBuffer[String] = ArrayBuffer.empty
    val read: ArrayBuffer[String] = ArrayBuffer.empty
    val streams: Streams = Streams(
      readFile = path => {
        read += path
        files.getOrElse(path, throw new NoSuchFileException(s"ENOENT: no such file, open '$path'"))
      },
      out = text => out += text,
      err = text => err += text,
    )
  }

  private val log = Seq(
    logLine(request = "GET /a HTTP/1.1", status = "200", seconds = "0.5"),
    logLine(request = "GET /b HTTP/1.1", status = "500", seconds = "2"),
    logLine(request = "POST /a HTTP/1.1", status = "404", seconds = "1"),
  ).mkString("\n") + "\n"

  describe("splitLines") {
    it("splits on newlines and drops the last empty piece") {
      assert(splitLines("a\nb\n") == Seq("a", "b"))
      assert(splitLines("a\nb") == Seq("a", "b"))
      assert(splitLines("") == Seq.empty)
    }

    it("keeps blank lines in the middle and strips carriage returns") {
      assert(splitLines("a\r\n\r\nb\r\n") == Seq("a", "", "b"))
      assert(splitLines("a\rb") == Seq("a\rb"))
    }
  }

  describe("isFileError") {
    it("is true for an error with a code") {
      assert(isFileError(new AccessDeniedException("x")) == true)
      assert(isFileError(new Exception("x")) == false)
      assert(isFileError("x") == false)
      assert(isFileError(Map("code" -> "x")) == false)
    }
  }

  describe("summaryOf") {
    it("parses, filters, and summarizes") {
      val result = summaryOf(log, options().copy(statuses = Seq("5xx", "4xx"), top = 1))
      assert(result.total == 2)
      assert(result.slowest.length == 1)
    }

    it("keeps the lines that did not parse") {
      val result = summaryOf(log + "garbage\n", options())
      assert(result.errors == Seq(LineError(4, "line does not match the access-log format")))
    }

    it("buckets, normalizes, and limits depth as asked") {
      val result = summaryOf(log, options().copy(bucket = "month", normalize = true, depth = 1))
      assert(result.buckets == Seq(Count("2025-10", 3)))
      assert(result.paths == Seq(Count("/a", 2), Count("/b", 1)))
    }
  }

  describe("run") {
    it("prints help and exits 0 without reading a file") {
      val f = Fake(Map.empty)
      assert(Cli.run(Seq("--help"), f.streams) == 0)
      assert(f.out == Seq(Options.usage() + "\n"))
      assert(f.read == Seq.empty)
      assert(f.err == Seq.empty)
    }

    it("prints a text report and exits 0") {
      val f = Fake(Map("a.log" -> log))
      assert(Cli.run(Seq("--sections", "status,slow", "--top", "2", "a.log"), f.streams) == 0)
      assert(f.read == Seq("a.log"))
      assert(f.err == Seq.empty)
      assert(f.out.length == 1)
      assert(f.out(0) ==
        Seq(
          "Requests: 3",
          "Bytes sent: 6.8 KiB",
          "Unparsed lines: 0",
          "",
          "Requests by status",
          "------------------",
          "key            requests  share                 chart",
          "200 OK                1  33.3%  ####################",
          "404 Not Found         1  33.3%  ####################",
          "",
          "Slowest requests",
          "----------------",
          "line    time  request  status",
          "2     2.00 s   GET /b     500",
          "3     1.00 s  POST /a     404",
          "",
        ).mkString("\n"),
      )
    }

    it("prints json and csv and markdown") {
      val json = Fake(Map("a.log" -> log))
      assert(Cli.run(Seq("-f", "json", "-s", "method", "a.log"), json.streams) == 0)
      assert(ujson.read(json.out(0))("sections")("method") == ujson.Arr(
        ujson.Obj("key" -> "GET", "requests" -> "2", "share" -> "66.7%", "chart" -> "####################"),
        ujson.Obj("key" -> "POST", "requests" -> "1", "share" -> "33.3%", "chart" -> "##########"),
      ))
      val csv = Fake(Map("a.log" -> log))
      assert(Cli.run(Seq("-f", "csv", "-s", "class", "a.log"), csv.streams) == 0)
      assert(csv.out(0).contains("class,2xx,1,33.3%"))
      val markdown = Fake(Map("a.log" -> log))
      assert(Cli.run(Seq("-f", "markdown", "-s", "class", "a.log"), markdown.streams) == 0)
      assert(markdown.out(0).contains("## Requests by status class"))
    }

    it("exits 1 when some lines did not parse, and still prints the report") {
      val f = Fake(Map("a.log" -> (log + "garbage\n")))
      assert(Cli.run(Seq("-s", "errors", "a.log"), f.streams) == 1)
      assert(f.out(0).contains("Unparsed lines: 1"))
      assert("4 +line does not match the access-log format".r.findFirstIn(f.out(0)).isDefined)
      assert(f.err == Seq.empty)
    }

    it("exits 2 with the usage on a usage error") {
      val f = Fake(Map.empty)
      assert(Cli.run(Seq("--top"), f.streams) == 2)
      assert(f.out == Seq.empty)
      assert(f.err == Seq(s"logsum: --top needs a value\n${Options.usage()}\n"))
    }

    it("exits 2 on a bad time") {
      val f = Fake(Map("a.log" -> log))
      assert(Cli.run(Seq("--since", "soon", "a.log"), f.streams) == 2)
      assert(f.err(0).contains("bad time \"soon\""))
    }

    it("exits 2 when the file cannot be read") {
      val f = Fake(Map.empty)
      assert(Cli.run(Seq("missing.log"), f.streams) == 2)
      assert(f.err == Seq("logsum: cannot read file: ENOENT: no such file, open 'missing.log'\n"))
    }

    it("passes on any other error") {
      val streams = Fake(Map.empty).streams.copy(readFile = _ => throw new IllegalStateException("boom"))
      throwsIncluding("boom") { Cli.run(Seq("a.log"), streams) }
    }
  }

  describe("realStreams") {
    it("reads files and writes to the process streams") {
      val streams = realStreams()
      val stdout = new ByteArrayOutputStream()
      val stderr = new ByteArrayOutputStream()
      Console.withOut(new PrintStream(stdout, true, "UTF-8")) {
        Console.withErr(new PrintStream(stderr, true, "UTF-8")) {
          streams.out("to out")
          streams.err("to err")
        }
      }
      assert(stdout.toString("UTF-8") == "to out")
      assert(stderr.toString("UTF-8") == "to err")
      assert(streams.readFile("src/test/scala/logsum/Support.scala").contains("def logLine"))
      intercept[IOException] { streams.readFile("/no/such/file") }
    }
  }
}
