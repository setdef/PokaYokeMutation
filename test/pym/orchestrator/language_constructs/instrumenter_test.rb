# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/site_case")

# Checks the instrumented source, the red rabbits that get no switch, the errors,
# and the hits that switches record.
class InstrumenterTest < Minitest::Test
  include SiteCase

  def test_a_site_with_one_red_rabbit_gets_a_ternary
    expected = "total = (::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (a - b)) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + b)))\n"

    assert_equal(expected, instrument("total = a + b\n", ["a + b", "a - b"]).source)
  end

  def test_a_site_with_several_red_rabbits_gets_an_if_elsif_chain
    result = instrument("total = a + b\n", ["a + b", "a - b"], ["a + b", "a * b"], ["a + b", "0"])
    expected = "total = (if ::PokaYokeMutation::Active.id == 1 then (::PokaYokeMutation::Active.ran; (a - b)) " \
      "elsif ::PokaYokeMutation::Active.id == 2 then (::PokaYokeMutation::Active.ran; (a * b)) " \
      "elsif ::PokaYokeMutation::Active.id == 3 then (::PokaYokeMutation::Active.ran; (0)) " \
      "else (::PokaYokeMutation::Active.hit(1, 2, 3); (a + b)) end)\n"

    assert_equal(expected, result.source)
  end

  def test_an_inner_switch_goes_in_the_outer_original_branch_only
    result = instrument("total = a + b * c\n", ["a + b * c", "a - b * c"], ["b * c", "b / c"])
    expected = "total = (::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (a - b * c)) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + (::PokaYokeMutation::Active.id == 2 ? " \
      "(::PokaYokeMutation::Active.ran; (b / c)) : (::PokaYokeMutation::Active.hit(2); (b * c))))))\n"

    assert_equal(expected, result.source)
  end

  def test_no_red_rabbits_leave_the_source_as_it_was
    source = "# frozen_string_literal: true\n\ntotal = a + b # Why.\n"

    assert_equal(source, instrumented(source, []).source)
  end

  def test_everything_outside_the_switches_stays_as_it_was
    source = "# frozen_string_literal: true\n# The total.\ntotal = a + b # Why.\n__END__\na + b\n"
    result = instrument(source, ["a + b", "a - b"])

    switch = "(::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (a - b)) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + b)))"

    assert_equal(source.sub("a + b", switch), result.source)
  end

  def test_a_multi_line_red_rabbit_goes_on_one_line
    result = instrument("def total(a, b)\n  a + b\nend\n", %w[total sum])
    expected = "(::PokaYokeMutation::Active.id == 1 ? " \
      "(::PokaYokeMutation::Active.ran; (def sum(a, b) a.+(b); end)) : " \
      "(::PokaYokeMutation::Active.hit(1); (def total(a, b)\n  a + b\nend)))\n"

    assert_equal(expected, result.source)
  end

  def test_a_red_rabbit_whose_text_parses_only_in_its_parentheses_gets_a_switch
    # The plain red rabbit is (a) + (b), which parses, though the text a) + (b
    # doesn't parse alone.
    result = instrument("total = a + b\n", ["a + b", "a) + (b"])
    expected = "total = (::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (a) + (b)) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + b)))\n"

    assert_equal([expected, []], [result.source, skips(result)])
  end

  def test_a_guard_holds_its_own_switch_inside_a_pattern
    result = instrument("case 5\nin Integer => y if y > 1\n  p y\nend\n", ["y > 1", "y > 9"])

    switch = "(::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (y > 9)) :"

    assert_includes(result.source, "in Integer => y if #{switch}")
  end

  def test_a_pinned_expression_holds_its_own_switch_inside_a_pattern
    result = instrument("case 5\nin ^(2 + 3) then p :five\nend\n", ["2 + 3", "9"])

    assert_includes(result.source, "in ^((::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (9)) :")
  end

  def test_the_source_keeps_its_encoding
    source = "s = 'é'\np s + 'b'\n"

    assert_equal(Encoding::UTF_8, instrument(source, ["'b'", "'c'"]).source.encoding)
  end

  def test_an_edit_after_a_multibyte_character
    assert_site("s = 'é'\np s + 'b'\n", ["'b'", "'c'"], holder: Prism::StringNode)
  end

  def test_a_switch_records_a_hit_each_time_its_original_branch_runs
    source = "def f\n  1 + 2\nend\ndef g\n  3 + 4\nend\np f\n"

    assert_equal("1", hits(instrument(source, ["1 + 2", "1 - 2"], ["3 + 4", "3 - 4"]).source))
  end

  def test_the_switch_of_an_emptied_body_records_its_hit_when_the_body_runs
    source = "def f\n  x = 1\n  x + 1\nend\ndef g\n  y = 2\n  y * 3\nend\np f\n"

    assert_equal("1", hits(instrument(source, ["x = 1\n  x + 1", "nil"], ["y = 2\n  y * 3", "nil"]).source))
  end

  def test_a_switch_records_no_hit_for_an_inner_site_while_its_red_rabbit_runs
    source = "p(1 + 2 * 3)\n"
    result = instrument(source, ["1 + 2 * 3", "1 - 2 * 3"], ["2 * 3", "2 / 3"])

    assert_equal(["1 2", ""], [hits(result.source), hits(result.source, 1)])
  end

  def hits(instrumented, active = nil)
    Dir.mktmpdir do |folder|
      path = File.join(folder, "hits")
      run_ruby(folder, instrumented, active, hits: path)
      File.read(path)
    end
  end
end
