# frozen_string_literal: true

require_relative("support/doc_links_case")

# Checks that DocLinks finds each relative link in Markdown that points to a
# file that isn't there, and says where the link is.
class DocLinksTest < DocLinksCase
  def test_a_link_to_a_page_is_clear
    assert_empty(faults(page("[b](b.md)\n")))
  end

  def test_a_link_to_a_page_that_is_not_there_is_a_fault
    assert_equal([missing_file("gone.md")], faults(page("[x](gone.md)\n")))
  end

  def test_a_path_starts_from_the_folder_of_the_page
    assert_empty(faults(page("[top](../README.md) [b](./b.md) [up](../docs/b.md)\n")))
  end

  def test_a_path_that_leaves_the_repository_is_a_fault_even_when_a_file_is_there
    assert_equal([missing_file("../../x.md")], faults(page("[x](../../x.md)\n")))
  end

  def test_a_fault_names_the_line_of_the_link
    assert_equal([missing_file("gone.md", 3)], faults(page("one\n\ntwo [x](gone.md)\n")))
  end

  def test_a_link_to_a_file_that_is_not_markdown_is_clear_when_the_file_is_there
    assert_empty(faults(page("[code](../lib/a.rb) ![map](images/map.png) [all](images/)\n")))
  end

  def test_a_link_to_a_file_that_is_not_markdown_is_a_fault_when_the_file_is_not_there
    assert_equal([missing_file("../lib/z.rb")], faults(page("[code](../lib/z.rb)\n")))
  end

  def test_a_fragment_of_a_file_that_is_not_markdown_is_not_checked
    assert_empty(faults(page("[line](../lib/a.rb#L10)\n")))
  end

  def test_a_path_can_be_written_as_percent_encoded_text
    assert_empty(faults(page("[a](my%20page.md)\n", ["docs/my page.md", "x\n"])))
  end

  def test_a_web_address_and_other_schemes_are_clear
    text = "[w](https://example.com/x.md#y) [m](mailto:a@example.com) [p](//example.com/z.md) <https://example.com/q>\n"

    assert_empty(faults(page(text)))
  end

  def test_every_fault_of_every_page_is_reported_in_the_order_of_the_pages_and_lines
    pages = [["b.md", "[x](gone.md)\n"], ["a.md", "[y](gone.md)\n\n[z](missing.md)\n"]].to_h

    assert_equal(
      [
        missing_file("gone.md", from: "b.md"),
        missing_file("gone.md", from: "a.md"),
        missing_file("missing.md", 3, from: "a.md"),
      ],
      faults(pages)
    )
  end
end
