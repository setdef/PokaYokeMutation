# frozen_string_literal: true

require "test_helper"
require "json"

TABLE = Table.new(
  name: "path",
  title: "Requests by path",
  headers: %w[key requests],
  rows: [
    ["/index.html", "12"],
    ["/a", "3"]
  ]
)

EMPTY = Table.new(name: "errors", title: "Errors", headers: %w[line problem], rows: [])

describe "render" do
  let(:totals) { summary(total: 15, bytes: 2048, errors: [LineError.new(line_number: 1, message: "x")]) }

  describe "overview" do
    it "lists requests, bytes, and unparsed lines" do
      assert_equal ["Requests: 15", "Bytes sent: 2.0 KiB", "Unparsed lines: 1"], Logsum.overview(totals)
    end
  end

  describe "column_widths" do
    it "takes the widest of the header and the cells" do
      assert_equal [11, 8], Logsum.column_widths(TABLE)
      assert_equal [4, 7], Logsum.column_widths(EMPTY)
    end
  end

  describe "text_row" do
    it "left-aligns the first column, right-aligns the rest, and trims the end" do
      assert_equal "a       1", Logsum.text_row(%w[a 1], [3, 4])
      assert_equal "a    b   c", Logsum.text_row(%w[a b c], [2, 2, 2])
      assert_equal "a", Logsum.text_row(["a", ""], [3, 2])
    end
  end

  describe "render_text_table" do
    it "draws a title, an underline, headers, and rows" do
      assert_equal(
        [
          "",
          "Requests by path",
          "----------------",
          "key          requests",
          "/index.html        12",
          "/a                  3"
        ],
        Logsum.render_text_table(TABLE)
      )
    end

    it "says none for a table with no rows" do
      assert_equal ["", "Errors", "------", "(none)"], Logsum.render_text_table(EMPTY)
    end
  end

  describe "render_text" do
    it "joins the overview and the tables" do
      assert_equal(
        "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n\nErrors\n------\n(none)\n",
        Logsum.render_text(totals, [EMPTY])
      )
    end

    it "prints only the overview when there are no tables" do
      assert_equal "Requests: 15\nBytes sent: 2.0 KiB\nUnparsed lines: 1\n", Logsum.render_text(totals, [])
    end
  end

  describe "row_object" do
    it "pairs headers with cells" do
      assert_equal({ "a" => "1", "b" => "2" }, Logsum.row_object(%w[a b], %w[1 2]))
    end
  end

  describe "render_json" do
    it "writes the totals and each section" do
      parsed = JSON.parse(Logsum.render_json(totals, [TABLE, EMPTY]))
      assert_equal(
        {
          "requests" => 15,
          "bytes" => 2048,
          "unparsed" => 1,
          "sections" => {
            "path" => [
              { "key" => "/index.html", "requests" => "12" },
              { "key" => "/a", "requests" => "3" }
            ],
            "errors" => []
          }
        },
        parsed
      )
    end

    it "indents by two spaces and ends with a newline" do
      text = Logsum.render_json(totals, [])
      assert text.start_with?("{\n  \"requests\": 15")
      assert text.end_with?("}\n")
    end
  end

  describe "csv" do
    it "quotes only what needs it" do
      assert_equal 'a,"b,c"', Logsum.csv_line(["a", "b,c"])
    end

    it "writes a header and a row for each table row" do
      assert_equal(
        "section,label,value,extra\npath,/index.html,12\npath,/a,3\n",
        Logsum.render_csv([TABLE, EMPTY])
      )
    end

    it "writes only the header for no tables" do
      assert_equal "section,label,value,extra\n", Logsum.render_csv([])
    end
  end

  describe "markdown" do
    it "writes a row" do
      assert_equal "| a | b\\|c |", Logsum.markdown_row(["a", "b|c"])
    end

    it "writes a table with a divider" do
      assert_equal(
        [
          "",
          "## Requests by path",
          "",
          "| key | requests |",
          "| --- | --- |",
          "| /index.html | 12 |",
          "| /a | 3 |"
        ],
        Logsum.render_markdown_table(TABLE)
      )
    end

    it "writes the overview as a list, then the tables" do
      assert_equal(
        "- Requests: 15\n- Bytes sent: 2.0 KiB\n- Unparsed lines: 1\n\n## Errors\n\n| line | problem |\n| --- | --- |\n",
        Logsum.render_markdown(totals, [EMPTY])
      )
    end
  end

  describe "render" do
    it "picks the format" do
      assert_equal Logsum.render_text(totals, [TABLE]), Logsum.render("text", totals, [TABLE])
      assert_equal Logsum.render_json(totals, [TABLE]), Logsum.render("json", totals, [TABLE])
      assert_equal Logsum.render_csv([TABLE]), Logsum.render("csv", totals, [TABLE])
      assert_equal Logsum.render_markdown(totals, [TABLE]), Logsum.render("markdown", totals, [TABLE])
    end

    it "falls back to text" do
      assert_equal Logsum.render_text(totals, [TABLE]), Logsum.render("anything", totals, [TABLE])
    end
  end
end
