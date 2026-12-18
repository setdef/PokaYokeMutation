package logsum

import org.scalatest.funspec.AnyFunSpec
import Format.*

class FormatSpec extends AnyFunSpec {
  describe("formatBytes") {
    it("uses the largest unit below 1024 of the next") {
      assert(formatBytes(0) == "0 B")
      assert(formatBytes(1023) == "1023 B")
      assert(formatBytes(1024) == "1.0 KiB")
      assert(formatBytes(1536) == "1.5 KiB")
      assert(formatBytes(1024 * 1024 - 1) == "1024.0 KiB")
      assert(formatBytes(1024 * 1024) == "1.0 MiB")
      assert(formatBytes(5 * 1024 * 1024) == "5.0 MiB")
      assert(formatBytes(1024 * 1024 * 1024 - 1) == "1024.0 MiB")
      assert(formatBytes(1024 * 1024 * 1024) == "1.0 GiB")
      assert(formatBytes(3L * 1024 * 1024 * 1024) == "3.0 GiB")
    }
  }

  describe("formatPercent") {
    it("gives one decimal") {
      assert(formatPercent(1, 3) == "33.3%")
      assert(formatPercent(1, 1) == "100.0%")
      assert(formatPercent(0, 5) == "0.0%")
    }

    it("gives 0.0% of nothing") {
      assert(formatPercent(0, 0) == "0.0%")
    }
  }

  describe("formatSeconds") {
    it("uses milliseconds below one second") {
      assert(formatSeconds(0) == "0 ms")
      assert(formatSeconds(0.1234) == "123 ms")
      assert(formatSeconds(0.9996) == "1000 ms")
    }

    it("uses seconds from one second") {
      assert(formatSeconds(1) == "1.00 s")
      assert(formatSeconds(12.5) == "12.50 s")
      assert(formatSeconds(2.5) == "2.50 s")
    }
  }

  describe("formatDuration") {
    it("shows seconds, minutes, or hours as needed") {
      assert(formatDuration(0) == "0s")
      assert(formatDuration(59) == "59s")
      assert(formatDuration(60) == "1m 00s")
      assert(formatDuration(125) == "2m 05s")
      assert(formatDuration(3599) == "59m 59s")
      assert(formatDuration(3600) == "1h 00m 00s")
      assert(formatDuration(3661) == "1h 01m 01s")
      assert(formatDuration(36000 + 59 * 60 + 59) == "10h 59m 59s")
    }
  }

  describe("bar") {
    it("scales a count to a width") {
      assert(bar(5, 10, 20) == "#" * 10)
      assert(bar(10, 10, 20) == "#" * 20)
      assert(bar(0, 10, 20) == "")
      assert(bar(1, 3, 20) == "#######")
    }

    it("is empty when the most is 0") {
      assert(bar(0, 0, 20) == "")
    }
  }

  describe("padding") {
    it("pads on the left and on the right") {
      assert(padLeft("ab", 4) == "  ab")
      assert(padRight("ab", 4) == "ab  ")
      assert(padLeft("abcd", 2) == "abcd")
    }
  }

  describe("csvField") {
    it("quotes a field only when it needs it") {
      assert(csvField("plain") == "plain")
      assert(csvField("a,b") == "\"a,b\"")
      assert(csvField("say \"hi\"") == "\"say \"\"hi\"\"\"")
      assert(csvField("a\nb") == "\"a\nb\"")
      assert(csvField("") == "")
    }
  }

  describe("markdownCell") {
    it("escapes the pipe") {
      assert(markdownCell("a|b|c") == "a\\|b\\|c")
      assert(markdownCell("plain") == "plain")
    }
  }
}
