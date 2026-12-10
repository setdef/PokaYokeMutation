# frozen_string_literal: true

require_relative("support/doc_links_case")

# Checks that DocLinks reads the links and the headings of Markdown as the host
# of the repository does: not those in code or comments, and those in tables
# and references.
class DocLinksMarkupTest < DocLinksCase
  def test_a_link_in_a_fenced_block_is_clear
    assert_empty(faults(page("```md\n[x](gone.md)\n```\n\n~~~\n[x](gone.md)\n~~~\n")))
  end

  def test_a_fenced_block_that_is_never_closed_runs_to_the_end_of_the_page
    assert_empty(faults(page("````md\n```\n[x](gone.md)\n")))
  end

  def test_a_heading_in_a_fenced_block_has_no_anchor
    text = "```sh\n# Not a heading\n```\n\n[a](#not-a-heading)\n"

    assert_equal([missing_heading("#not-a-heading", 5)], only(text))
  end

  def test_a_fault_after_a_fenced_block_names_its_line_in_the_file
    assert_equal([missing_file("gone.md", 5)], faults(page("```sh\nx\n```\n\n[x](gone.md)\n")))
  end

  def test_a_page_with_crlf_line_endings_has_the_same_fences_anchors_and_lines
    text = "# Top\r\n\r\n```sh\r\n[x](gone.md)\r\n```\r\n\r\n[a](#top) [b](missing.md)\r\n"

    assert_equal([missing_file("missing.md", 7)], faults(page(text)))
  end

  def test_a_link_in_an_indented_block_or_a_code_span_is_clear
    assert_empty(faults(page("Use `[x](gone.md)`.\n\n    [x](gone.md)\n")))
  end

  def test_a_link_in_a_comment_is_clear
    assert_empty(faults(page("<!-- [x](gone.md) -->\n")))
  end

  def test_a_reference_link_resolves_its_definition
    assert_equal([missing_file("gone.md")], faults(page("[x][r] and [r]\n\n[r]: gone.md\n")).uniq)
  end

  def test_a_link_in_a_table_cell_is_checked_and_its_line_is_the_one_where_the_table_starts
    assert_equal([missing_file("gone.md", 3)], faults(page("text\n\n| a |\n|---|\n| [x](gone.md) |\n")))
  end
end
