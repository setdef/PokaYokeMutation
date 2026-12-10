# frozen_string_literal: true

require_relative("support/doc_links_case")

# Checks that DocLinks matches the fragment of a link with the anchors that
# the host of the repository gives the headings of the page.
class DocLinksAnchorsTest < DocLinksCase
  def test_a_link_to_a_heading_of_another_page_is_clear
    assert_empty(faults(page("[b](b.md#beta)\n")))
  end

  def test_a_link_to_a_heading_that_the_page_lacks_is_a_fault
    assert_equal([missing_heading("b.md#alpha")], faults(page("[b](b.md#alpha)\n")))
  end

  def test_a_link_to_a_heading_of_the_same_page_is_clear
    assert_empty(only("# Beginning\n\n[up](#beginning)\n"))
  end

  def test_a_link_to_a_heading_that_the_same_page_lacks_is_a_fault
    assert_equal([missing_heading("#nothing", 3)], only("# Beginning\n\n[up](#nothing)\n"))
  end

  def test_an_empty_fragment_is_clear
    assert_empty(only("[top](#) [b](b.md#)\n"))
  end

  def test_an_anchor_is_the_heading_in_lowercase_with_hyphens_for_spaces
    assert_empty(only("## Install The Tool\n\n[a](#install-the-tool)\n"))
  end

  def test_an_anchor_drops_punctuation_and_keeps_letters_digits_underscores_and_hyphens
    assert_empty(only("## What's a `run`? (Part 2) in_a-row\n\n[a](#whats-a-run-part-2-in_a-row)\n"))
  end

  def test_an_anchor_keeps_a_hyphen_for_each_space_around_dropped_punctuation
    assert_empty(only("## Cats & dogs\n\n[a](#cats--dogs)\n"))
  end

  def test_an_anchor_keeps_the_letters_of_any_script
    assert_empty(only("## Café Überblick 日本語\n\n[a](#café-überblick-日本語)\n"))
  end

  def test_an_anchor_is_made_from_the_text_of_code_emphasis_and_links_in_a_heading
    text = "## The *new* `--fail-at` [flag](b.md) and \\_this\\_\n\n[a](#the-new---fail-at-flag-and-_this_)\n"

    assert_empty(only(text))
  end

  def test_an_anchor_keeps_the_hyphens_of_a_dash_that_markdown_would_typeset
    assert_empty(only("## One -- two --- three... four\n\n[a](#one----two-----three-four)\n"))
  end

  def test_an_anchor_is_made_from_the_character_of_an_entity
    assert_empty(only("## Caf&eacute; &amp; bar\n\n[a](#café--bar)\n"))
  end

  def test_a_setext_heading_has_an_anchor
    assert_empty(only("Setext Title\n------------\n\n[a](#setext-title)\n"))
  end

  def test_an_anchor_in_uppercase_is_not_the_one_that_the_heading_has
    assert_equal([missing_heading("#Beginning", 3)], only("# Beginning\n\n[up](#Beginning)\n"))
  end

  def test_repeated_headings_get_a_numeric_suffix
    text = "# Same\n\n# Same\n\n# Same\n\n[a](#same) [b](#same-1) [c](#same-2) [d](#same-3)\n"

    assert_equal([missing_heading("#same-3", 7)], only(text))
  end

  def test_a_heading_whose_text_is_a_suffixed_anchor_does_not_take_the_anchor_of_a_repeat
    text = "# Same\n\n# Same-1\n\n# Same\n\n[a](#same) [b](#same-1) [c](#same-2)\n"

    assert_empty(only(text))
  end

  def test_an_anchor_can_be_written_as_percent_encoded_text
    assert_empty(only("## Café\n\n[a](#caf%C3%A9)\n"))
  end
end
