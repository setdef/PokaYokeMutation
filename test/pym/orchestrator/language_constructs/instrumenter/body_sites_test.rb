# frozen_string_literal: true

require_relative("../../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../../support/site_case")

class BodySitesTest < Minitest::Test
  include SiteCase

  def test_the_body_of_a_method
    source = "def k(s)\n  k = s * 2\n  k + 1\nend\np k(3)\n"

    assert_site(source, ["k = s * 2\n  k + 1", "nil"], holder: Prism::StatementsNode)
  end

  def test_a_body_replaced_by_a_rescue_clause
    # The statements in parentheses, (1 rescue 2) on several lines, don't
    # parse, so the switch goes on the def, as the whole def with the
    # replacement in its body.
    source = "def k\n  k = 3\n  k\nend\np k\n"

    assert_site(source, ["k = 3\n  k", "1\nrescue\n  2"], holder: Prism::DefNode)
  end

  def test_the_body_of_an_elsif_whose_condition_holds_a_regexp_written_over_several_lines
    source = "def k(s)\n  if s == ''\n    1\n  elsif s =~ /a|\nb/x\n    k = 2\n    k\n  end\nend\np k(''), k('b')\n"

    assert_site(source, ["k = 2\n    k", "nil"], holder: Prism::StatementsNode)
  end

  def test_the_body_of_an_if_whose_elsif_holds_a_regexp_written_over_several_lines
    source = "def k(s)\n  if s == ''\n    k = 1\n    k\n  elsif s =~ /a|\nb/x\n    2\n  end\nend\np k(''), k('b')\n"

    assert_site(source, ["k = 1\n    k", "nil"], holder: Prism::StatementsNode)
  end

  def test_the_body_of_an_if_whose_condition_holds_a_regexp_written_over_several_lines
    source = "def k(s)\n  if / (a) |\n    (b) /x =~ s\n    k = $1\n    k\n  end\nend\np [k('a'), k('b')]\n"

    assert_site(source, ["k = $1\n    k", "nil"], holder: Prism::StatementsNode)
  end

  def test_the_body_of_a_when_beside_a_regexp_written_over_several_lines
    source = "def k(s)\n  case s\n  when ''\n    k = 1\n    k\n  when /a|\nb/x\n    2\n  end\nend\np k(''), k('b')\n"

    assert_site(source, ["k = 1\n    k", "nil"], holder: Prism::StatementsNode)
  end

  def test_the_body_of_a_method_with_a_rescue_whose_default_is_a_regexp_written_over_several_lines
    source = "def k(s = /a|\nb/x)\n  x = s.source\n  x.size\nrescue\n  0\nend\np k\n"

    assert_site(source, ["x = s.source\n  x.size", "nil"], holder: Prism::StatementsNode)
  end

  def test_the_body_of_a_block_whose_call_holds_a_regexp_written_over_several_lines
    source = "s = +'ab'\ns.gsub!(/ a |\n  b /x) { |c|\n  c = c.upcase\n  c * 2\n}\np s\n"

    assert_site(source, ["c = c.upcase\n  c * 2", "nil"], holder: Prism::StatementsNode)
  end
end
