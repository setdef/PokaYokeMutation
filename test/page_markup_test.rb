# frozen_string_literal: true

require_relative("test_helper")

require_relative("../tasks/page_markup")

# Checks how PageMarkup marks up a page's plain prose: literal text in code
# font, the first use of each term of the glossary linked, and the page's
# headings, code, and links as they were.
class PageMarkupTest < Minitest::Test
  parallelize_me!

  TERMS = GlossaryTerms.new(["Red rabbit", "Poka-yoke", "Miss rate", "Miss", "Error", "`Timeout`"], "terms.md")
  private_constant(:TERMS)

  def test_pym_and_its_commands_are_in_code_font
    assert_equal(
      "`pym verify` reads it, and `pym serve socket` and `pym` too.\n",
      markup("pym verify reads it, and pym serve socket and pym too.\n")
    )
  end

  def test_flags_and_their_parts_are_in_code_font
    assert_equal(
      "`-c` or `--config-file=my.kdl`, its `--no-` form, `=true`, and the flags after `--`.\n",
      markup("-c or --config-file=my.kdl, its --no- form, =true, and the flags after --.\n")
    )
  end

  def test_literal_values_names_and_files_are_in_code_font
    assert_equal(
      "`#null`, `\"50%\"`, `NO_COLOR`, `lib/`, `reports/mutation.json`, `_test.rb`, `zone.red`, and n/a.\n",
      markup("#null, \"50%\", NO_COLOR, lib/, reports/mutation.json, _test.rb, zone.red, and n/a.\n")
    )
  end

  def test_the_first_use_of_each_term_is_linked_in_any_case_and_number
    assert_equal(
      "[Red rabbits](terms.md#red-rabbit) and a red rabbit; a [miss rate](terms.md#miss-rate), a " \
        "[miss](terms.md#miss), [poka-yokes](terms.md#poka-yoke).\n",
      markup("Red rabbits and a red rabbit; a miss rate, a miss, poka-yokes.\n")
    )
  end

  def test_a_word_of_a_term_in_another_sense_stays_plain
    assert_equal("Standard error, then an [error](terms.md#error).\n", markup("Standard error, then an error.\n"))
  end

  def test_a_term_in_code_font_is_linked_in_code_font_once
    assert_equal("[`Timeout`](terms.md#timeout), then `Timeout`.\n", markup("Timeout, then Timeout.\n"))
  end

  def test_headings_code_links_and_comments_stay_as_they_are
    page = "## pym red rabbit\n\n```kdl\nzone.red 30\n```\n\n`pym` [red rabbit](x.md) <!-- pym -->\n"

    assert_equal(page, markup(page))
  end

  def test_an_asterisk_in_plain_prose_is_escaped
    assert_equal("a \\* b\n", markup("a * b\n"))
  end

  private def markup(page)
    PageMarkup.new(TERMS, %w[zone.red andon]).call(page)
  end
end
