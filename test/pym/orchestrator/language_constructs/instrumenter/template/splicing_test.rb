# frozen_string_literal: true

require_relative("../../../../../support/template_sites")
require_relative("../../../../../test_helper")

module PokaYokeMutation
  # Each switch goes inside the Ruby of one tag, and the instrumented template
  # renders, through each engine, what the original renders with no red rabbit
  # active, and with each red rabbit active what the template with only that
  # change made renders.
  class TemplateSplicingTest < Minitest::Test
    Instrumenter = Orchestrator::LanguageConstructs::Instrumenter
    private_constant(:Instrumenter)

    include TemplateSites

    parallelize_me!

    def test_an_operator_in_an_output_tag
      source = template("<p><%=", " a + b ", "%></p>\n")

      assert_template(source, [template_red_rabbit(source, 1, "a + b", "a - b")], locals: "a = 2\nb = 3\n")
    end

    def test_the_condition_of_an_if_whose_branches_are_in_other_tags
      source = template("<%", " if paid ", "%>Paid<%", " else ", "%>Due<%", " end ", "%>\n")

      assert_template(source, [template_red_rabbit(source, 1, "paid", "!paid")], locals: "paid = true\n")
    end

    def test_a_string_argument_of_a_call
      source = template("<p><%=", ' link("Save", "/save") ', "%></p>\n")
      locals = "def link(text, path) = %(<a href=\"\#{path}\">\#{text}</a>)\n"

      assert_template(source, [template_red_rabbit(source, 1, '"Save"', '""')], locals:)
    end

    def test_the_receiver_of_a_block_call_whose_body_is_in_other_tags
      source = template("<ul><%", " items.each do |item| ", "%><li><%=", " item ", "%></li><%", " end ", "%></ul>\n")

      assert_template(source, [template_red_rabbit(source, 1, "items", "items.reverse")], locals: "items = [1, 2]\n")
    end

    def test_a_tag_over_several_lines_keeps_the_templates_lines
      source = template("<p><%=", "\n  a +\n    b\n", "%></p>\n")

      assert_template(source, [template_red_rabbit(source, 1, "a +\n    b", "a - b")], locals: "a = 2\nb = 3\n")
    end

    def test_a_template_with_crlf_line_endings
      source = template("<p>\r\n<%=", " a * 2 ", "%>\r\n</p>\r\n")

      assert_template(source, [template_red_rabbit(source, 1, "a * 2", "a / 2")], locals: "a = 8\n")
    end

    def test_text_of_several_bytes_before_a_tag_on_its_line
      source = template("<p>€ é <%=", " a * 2 ", "%> ü</p>\n")

      assert_template(source, [template_red_rabbit(source, 1, "a * 2", "a / 2")], locals: "a = 8\n")
    end

    def test_the_instrumented_template_is_text_in_the_encoding_of_the_template
      source = template("<p>é <%=", " a * 2 ", "%></p>\n")
      result = instrumented_template(source, [template_red_rabbit(source, 1, "a * 2", "a / 2")])

      assert_equal([Encoding::UTF_8, true], [result.source.encoding, result.source.valid_encoding?])
    end

    # The template's Ruby takes the switches too, so that a switch which Ruby
    # can't parse stops the run in place of reaching an engine.
    def test_it_raises_when_the_templates_ruby_does_not_parse_with_the_switches
      ruby = Object.new
      ruby.define_singleton_method(:outcomes) { |_red_rabbits| [] }
      ruby.define_singleton_method(:spliced) { |_sites| raise(Instrumenter::Error, "does not parse") }
      source = Object.new
      source.define_singleton_method(:text) { "<%= a %>\n" }
      source.define_singleton_method(:instrumenter) { |_pool| ruby }

      error = assert_raises(Instrumenter::Error) { Instrumenter::Template::Splicing.new(source, nil).instrument([]) }
      assert_equal("does not parse", error.message)
    end

    def test_a_tag_that_trims_its_line
      source = template(
        "<ul>\n<%",
        " [1, 2].each do |n| ",
        "-%>\n  <li><%=",
        " n + 1 ",
        "%></li>\n<%",
        " end ",
        "-%>\n</ul>\n"
      )

      assert_template(source, [template_red_rabbit(source, 1, "n + 1", "n - 1")])
    end

    def test_an_escaping_output_tag_in_the_engines_that_have_one
      source = template("<p><%==", " a + b ", "%></p>\n")
      engines = %i[erubi capture_block action_view]

      assert_template(source, [template_red_rabbit(source, 1, "a + b", "a - b")], locals: "a = 2\nb = 3\n", engines:)
    end
  end
end
