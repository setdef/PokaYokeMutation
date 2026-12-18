# frozen_string_literal: true

require_relative("../../../../../support/template_sites")
require_relative("../../../../../test_helper")

# What an engine reads differently in a tag's Ruby, which a switch must not
# change, and the red rabbits that get no switch because of the tags.
class TemplateSplicingTrapsTest < Minitest::Test
  include TemplateSites

  parallelize_me!

  # Ruby allows a yield at the top of a partial script, as a layout has one,
  # and a template renders it inside a method that ActionView defines.
  def test_a_layout_that_yields
    source = template("<title><%=", ' title + "!" ', "%></title><%=", " yield ", "%>\n")
    result = instrumented_template(source, [template_red_rabbit(source, 1, '"!"', '""')])

    switch = '(::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; ("")) : ' \
      '(::PokaYokeMutation::Active.hit(1); ("!")))'

    assert_equal(["<title><%= title + #{switch} %></title><%= yield %>\n", []], [result.source, result.skipped])
  end

  # The switch opens with a parenthesis, so a replacement that starts right
  # after <% stays the tag's Ruby. The same edit made in the template, <%-a%>,
  # makes a trim mark of the -, and an engine reads the Ruby as a.
  def test_a_replacement_that_starts_at_the_start_of_a_tags_ruby
    source = template("<p><%", "a", "%></p><%=", "b", "%>\n")
    result = instrumented_template(source, [template_red_rabbit(source, 1, "a", "-a")])
    rendered = rendered([[result.source, 1], ["<p><%(-a)%></p><%=b%>\n"]], locals: "a = 1\nb = 2\n")

    assert_equal(rendered.first, rendered.last)
    assert_includes(result.source, "<p><%(::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (-a))")
  end

  def test_a_replacement_with_a_line_break_goes_on_one_line
    source = template("<p><%=", " a + b ", "%></p>\n")

    assert_template(source, [template_red_rabbit(source, 1, "a + b", "a -\n b")], locals: "a = 2\nb = 3\n")
  end

  # An engine reads the first %> as the end of the tag, so the switch would
  # leave the rest of the tag as text.
  def test_a_red_rabbit_whose_text_holds_the_closing_of_a_tag_gets_no_switch
    source = template("<p><%=", ' "%" + ">" ', "%></p>\n")
    result = instrumented_template(source, [template_red_rabbit(source, 1, '"%" + ">"', '"%>"')])

    assert_equal([[1, :closes_tag]], template_skips(result))
    assert_equal(source.text, result.source)
  end

  # An engine reads only %> as the end of a tag, so a red rabbit whose text
  # holds a % or a > on its own gets a switch.
  def test_a_red_rabbit_whose_text_holds_a_percent_sign_or_a_greater_than_sign_gets_a_switch
    source = template("<p><%=", " a * b ", "%></p>\n")
    red_rabbits = [template_red_rabbit(source, 1, "a * b", "a % b"), template_red_rabbit(source, 2, "a * b", "a > b")]
    result = assert_template(source, red_rabbits, locals: "a = 7\nb = 4\n")

    assert_empty(template_skips(result))
  end

  # The call's method and its block lie in tags of their own, and no node
  # that holds them both lies in one tag.
  def test_a_red_rabbit_of_a_call_whose_block_spans_tags_gets_no_switch
    source = template("<ul><%", " items.each do |item| ", "%><li><%=", " item ", "%></li><%", " end ", "%></ul>\n")
    result = instrumented_template(source, [template_red_rabbit(source, 1, "each", "reverse_each")])

    assert_equal([[[1, :no_switch_site]], source.text], [template_skips(result), result.source])
  end
end
