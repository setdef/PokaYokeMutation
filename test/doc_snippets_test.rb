# frozen_string_literal: true

require_relative("support/doc_snippets")
require_relative("test_helper")

# Whether a snippet is found by the heading above it and by its mark as
# wrong, and whether a page that doesn't give exactly one raises.
class DocSnippetsTest < Minitest::Test
  parallelize_me!

  PAGE = <<~MARKDOWN
    # A page

    ## First

    ```ruby
    # first.rb
    puts("right")
    ```

    ### Second

    ```ruby
    # second.rb
    # Wrong: this one fails.
    puts("wrong")
    ```

    ```ruby
    puts("another right")
    ```

    ## Third

    ```yaml
    # not a heading
    key: value
    ```

    ```ruby
    puts("third")
    ```
  MARKDOWN
  private_constant(:PAGE)

  def snippets
    DocSnippets.new(PAGE)
  end

  def test_a_right_snippet_is_the_one_under_its_heading
    assert_equal("# first.rb\nputs(\"right\")\n", snippets.ruby("First"))
  end

  def test_a_wrong_snippet_is_the_one_that_the_page_marks
    assert_equal("# second.rb\n# Wrong: this one fails.\nputs(\"wrong\")\n", snippets.ruby("Second", wrong: true))
  end

  def test_a_comment_in_a_block_of_another_language_is_no_heading
    assert_equal("puts(\"third\")\n", snippets.ruby("Third"))
  end

  def test_a_section_with_no_snippet_of_the_kind_raises
    error = assert_raises(ArgumentError) { snippets.ruby("First", wrong: true) }

    assert_equal("0 wrong snippets under First.", error.message)
  end

  def test_a_section_that_the_page_lacks_raises
    assert_raises(ArgumentError) { snippets.ruby("Fourth") }
  end

  def test_a_section_with_two_snippets_of_the_kind_raises
    markdown = "## Twice\n\n```ruby\na\n```\n\n```ruby\nb\n```\n"

    error = assert_raises(ArgumentError) { DocSnippets.new(markdown).ruby("Twice") }

    assert_equal("2 right snippets under Twice.", error.message)
  end

  def test_the_blocks_under_a_heading_are_each_language_and_code_in_order
    wrong = "# second.rb\n# Wrong: this one fails.\nputs(\"wrong\")\n"
    expected = [["ruby", wrong], ["ruby", "puts(\"another right\")\n"]]

    assert_equal(expected, snippets.blocks("Second"))
  end

  def test_the_blocks_of_a_block_without_a_language_have_an_empty_one
    assert_equal([["", "plain\n"]], DocSnippets.new("## Plain\n\n```\nplain\n```\n").blocks("Plain"))
  end

  def test_a_heading_with_no_blocks_raises
    error = assert_raises(ArgumentError) { DocSnippets.new("## Empty\n\nText.\n").blocks("Empty") }

    assert_equal("No blocks under Empty.", error.message)
  end

  def test_the_page_of_the_docs_that_it_names_is_read
    assert_includes(DocSnippets.of("how-to/verify-a-rails-app.md").ruby("With rspec-rails"), "PYM_WORKER")
  end
end
