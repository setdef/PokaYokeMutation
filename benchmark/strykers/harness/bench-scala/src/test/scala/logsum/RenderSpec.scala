package logsum

import org.scalatest.funspec.AnyFunSpec
import Render.*
import Support.*

class RenderSpec extends AnyFunSpec {
  private val table = Table(
    name = "path",
    title = "Requests by path",
    headers = Seq("key", "requests"),
    rows = Seq(
      Seq("/index.html", "12"),
      Seq("/a", "3"),
    ),
  )

  private val empty = Table(name = "errors", title = "Errors", headers = Seq("line", "problem"), rows = Seq.empty)
  private val totals = summary(total = 15, bytes = 2048, errors = Seq(LineError(1, "x")))

  describe("overview") {
    it("lists requests, bytes, and unparsed lines") {
      assert(overview(totals) == Seq("Requests: 15", "Bytes sent: 2.0 KiB", "Unparsed lines: 1"))
    }
  }

  describe("columnWidths") {
    it("takes the widest of the header and the cells") {
      assert(columnWidths(table) == Seq(11, 8))
      assert(columnWidths(empty) == Seq(4, 7))
    }
  }

  describe("textRow") {
    it("left-aligns the first column, right-aligns the rest, and trims the end") {
      assert(textRow(Seq("a", "1"), Seq(3, 4)) == "a       1")
      assert(textRow(Seq("a", "b", "c"), Seq(2, 2, 2)) == "a    b   c")
      assert(textRow(Seq("a", ""), Seq(3, 2)) == "a")
    }
  }

  describe("renderTextTable") {
    it("draws a title, an underline, headers, and rows") {
      assert(renderTextTable(table) == Seq(
        "",
        "Requests by path",
        "----------------",
        "key          requests",
        "/index.html        12",
        "/a                  3",
      ))
    }

    it("says none for a table with no rows") {
      assert(renderTextTable(empty) == Seq("", "Errors", "------", "(none)"))
    }
  }

  describe("renderText") {
    it("joins the overview and the tables") {
      assert(renderText(totals, Seq(empty)) ==
        "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n\nErrors\n------\n(none)\n")
    }

    it("prints only the overview when there are no tables") {
      assert(renderText(totals, Seq.empty) == "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n")
    }
  }

  describe("rowObject") {
    it("pairs headers with cells") {
      assert(rowObject(Seq("a", "b"), Seq("1", "2")) == ujson.Obj("a" -> "1", "b" -> "2"))
    }
  }

  describe("renderJson") {
    it("writes the totals and each section") {
      val parsed = ujson.read(renderJson(totals, Seq(table, empty)))
      assert(parsed == ujson.Obj(
        "requests" -> 15,
        "bytes" -> 2048,
        "unparsed" -> 1,
        "sections" -> ujson.Obj(
          "path" -> ujson.Arr(
            ujson.Obj("key" -> "/index.html", "requests" -> "12"),
            ujson.Obj("key" -> "/a", "requests" -> "3"),
          ),
          "errors" -> ujson.Arr(),
        ),
      ))
    }

    it("indents by two spaces and ends with a newline") {
      val text = renderJson(totals, Seq.empty)
      assert(text.startsWith("{\n  \"requests\": 15") == true)
      assert(text.endsWith("}\n") == true)
    }
  }

  describe("csv") {
    it("quotes only what needs it") {
      assert(csvLine(Seq("a", "b,c")) == "a,\"b,c\"")
    }

    it("writes a header and a row for each table row") {
      assert(renderCsv(Seq(table, empty)) == "section,label,value,extra\npath,/index.html,12\npath,/a,3\n")
    }

    it("writes only the header for no tables") {
      assert(renderCsv(Seq.empty) == "section,label,value,extra\n")
    }
  }

  describe("markdown") {
    it("writes a row") {
      assert(markdownRow(Seq("a", "b|c")) == "| a | b\\|c |")
    }

    it("writes a table with a divider") {
      assert(renderMarkdownTable(table) == Seq(
        "",
        "## Requests by path",
        "",
        "| key | requests |",
        "| --- | --- |",
        "| /index.html | 12 |",
        "| /a | 3 |",
      ))
    }

    it("writes the overview as a list, then the tables") {
      assert(renderMarkdown(totals, Seq(empty)) ==
        "- Requests: 15\n- Bytes sent: 2.0 KiB\n- Unparsed lines: 1\n\n## Errors\n\n| line | problem |\n| --- | --- |\n")
    }
  }

  describe("render") {
    it("picks the format") {
      assert(render("text", totals, Seq(table)) == renderText(totals, Seq(table)))
      assert(render("json", totals, Seq(table)) == renderJson(totals, Seq(table)))
      assert(render("csv", totals, Seq(table)) == renderCsv(Seq(table)))
      assert(render("markdown", totals, Seq(table)) == renderMarkdown(totals, Seq(table)))
    }

    it("falls back to text") {
      assert(render("anything", totals, Seq(table)) == renderText(totals, Seq(table)))
    }
  }
}
