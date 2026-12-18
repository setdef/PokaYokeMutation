# frozen_string_literal: true

require_relative("../../support/template_instrumentation")
require_relative("../../test_helper")
require "stringio"

module PokaYokeMutation
  # Checks what the stages that parse each file, find its red rabbits, and
  # instrument it do with an ERB template, given the tags that a parser of
  # tags would find in it.
  class InstrumentationTemplateFilesTest < Minitest::Test
    include TemplateInstrumentation

    parallelize_me!

    def test_a_templates_red_rabbits_are_at_the_templates_offsets
      written_template("app/cart.html.erb", "<p><%=", [:code, " a + b "], "%></p>\n")
      red_rabbit = instrumented_templates(%w[app/cart.html.erb]).red_rabbits.first

      assert_equal(
        ["app/cart.html.erb", 7, 12, "a - b"],
        [red_rabbit.file, red_rabbit.start_offset, red_rabbit.end_offset, red_rabbit.replacement]
      )
    end

    def test_a_template_goes_to_the_cache_with_its_text_and_its_switches_in_its_text
      written_template("app/cart.html.erb", "<p><%=", [:code, " a + b "], "%></p>\n")
      found = instrumented_templates(%w[app/cart.html.erb])
      cached = found.cached.templates[File.join(@root, "app/cart.html.erb")]

      assert_equal(
        [
          "<p><%= a + b %></p>\n", "<p><%= (::PokaYokeMutation::Active.id == 1 ? (::PokaYokeMutation::Active.ran; (a - b))", {}
        ],
        [cached.text, cached.instrumented[0, 86], found.cached.sources]
      )
    end

    def test_a_templates_red_rabbits_take_the_ids_after_the_files_before_it
      written_template("app/flag.html.erb", "<%=", [:code, " true "], "%>\n")
      found = instrumented_templates(%w[lib/cart.rb app/flag.html.erb lib/flag.rb])

      assert_equal(
        [[1, "lib/cart.rb"], [2, "app/flag.html.erb"], [3, "lib/flag.rb"]],
        found.red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.file] }
      )
    end

    # A layout's yield is a syntax error in a whole script, and an engine
    # compiles a template's code into a method.
    def test_the_ruby_of_a_template_parses_as_a_partial_script
      written_template("app/layout.html.erb", "<body><%=", [:code, " yield + 1 "], "%></body>\n")

      assert_equal(["yield - 1"], instrumented_templates(%w[app/layout.html.erb]).red_rabbits.map(&:replacement))
    end

    def test_a_template_whose_ruby_does_not_parse_is_named_in_a_warning_and_the_others_go_on
      written_template("app/broken.html.erb", "<%", [:code, " if a + b "], "%>\n<p>\n")
      warnings = StringIO.new
      found = instrumented_templates(%w[app/broken.html.erb lib/cart.rb], warnings:)

      assert_equal(
        "Warning: pym doesn't make red rabbits from app/broken.html.erb, because it can't parse the Ruby in the " \
          "template's tags as Ruby 4.0.2: unexpected end-of-input, assuming it is closing the parent top level " \
          "context, on line 2.\n",
        warnings.string
      )
      assert_equal([[1, "lib/cart.rb"]], found.red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.file] })
    end

    def test_a_template_whose_ruby_does_not_parse_goes_to_the_cache_unchanged
      written_template("app/broken.html.erb", "<%", [:code, " if a + b "], "%>\n<p>\n")
      found = instrumented_templates(%w[app/broken.html.erb])
      cached = found.cached.templates[File.join(@root, "app/broken.html.erb")]

      assert_equal("<% if a + b %>\n<p>\n", cached.instrumented)
    end

    def test_a_template_whose_tags_the_parser_cannot_read_is_named_in_a_warning_and_the_others_go_on
      reason = "Herb can't read the template's tags: an unclosed tag"
      write("app/broken.html.erb", @tags.unread("<p>\n<% a ", reason, 2))
      warnings = StringIO.new
      found = instrumented_templates(%w[app/broken.html.erb lib/cart.rb], warnings:)

      assert_equal(
        "Warning: pym doesn't make red rabbits from app/broken.html.erb, because Herb can't read the template's " \
          "tags: an unclosed tag, on line 2.\n",
        warnings.string
      )
      assert_equal([[1, "lib/cart.rb"]], found.red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.file] })
    end
  end
end
