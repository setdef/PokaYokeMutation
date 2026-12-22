# frozen_string_literal: true

require_relative("../../tasks/page_markup")
require_relative("../test_helper")

# Holds PageMarkup, which marks up the prose of the reference pages that
# tasks/usage_pages.rb writes from pym.usage.kdl, to what a reader of those
# pages needs from it.
class PageMarkupTest < Minitest::Test
  parallelize_me!

  def test_a_web_address_stays_as_it_is_so_that_the_page_links_it
    marked = markup.call("Documentation: https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/README.md\n")

    assert_equal("Documentation: https://github.com/setdef/PokaYokeMutation/blob/trunk/docs/README.md\n", marked)
  end

  def test_a_web_address_ends_before_the_punctuation_after_it
    marked = markup.call("Ask at https://forum.setdef.com/c/pym/16, and name lib/invoice.rb.\n")

    assert_equal("Ask at https://forum.setdef.com/c/pym/16, and name `lib/invoice.rb`.\n", marked)
  end

  def test_a_path_in_prose_is_in_code_font
    assert_equal("`pym` reads `.config/pym/config.kdl`.\n", markup.call("pym reads .config/pym/config.kdl.\n"))
  end

  private def markup
    PageMarkup.new(GlossaryTerms.new([], "glossary.md"), [])
  end
end
