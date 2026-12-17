# frozen_string_literal: true

require_relative("../../support/template_instrumentation")
require_relative("../../test_helper")
require "stringio"

module PokaYokeMutation
  # Checks the permit comments of an ERB template: a Ruby comment in a code
  # tag, or a comment tag's comment, each covering lines of the template.
  class InstrumentationTemplatePermitsTest < Minitest::Test
    include TemplateInstrumentation

    parallelize_me!

    # A template with a permit comment, given as its tag's parts, on line 1,
    # a line of text, and a red rabbit of each language construct on lines 3
    # and 4: a + b (red rabbit 1) and true (red rabbit 2).
    def permitted(*permit)
      written_template(
        "app/total.html.erb",
        *permit,
        "%>\n<p>Total</p>\n<%=",
        [:code, " a + b "],
        "%>\n<%=",
        [:code, " true "],
        "%>\n"
      )
      instrumented_templates(%w[app/total.html.erb])
    end

    def test_a_permit_comment_in_a_code_tag_covers_the_next_line_that_holds_a_ruby_tag
      found = permitted("<%", [:code, " # pym permit next-line all: the sum is checked elsewhere "])

      assert_equal([[[1, "Ignored", "the sum is checked elsewhere"]], [2]], [unrun_of(found), switched(found)])
    end

    def test_a_permit_comment_in_a_comment_tag_covers_the_next_line_that_holds_a_ruby_tag
      found = permitted("<%", [:comment, "# pym permit next-line all: the sum is checked elsewhere "])

      assert_equal([[[1, "Ignored", "the sum is checked elsewhere"]], [2]], [unrun_of(found), switched(found)])
    end

    def test_a_permit_comment_in_a_comment_tag_covers_the_rest_of_the_template
      found = permitted("<%", [:comment, "# pym permit BooleanLiteral: a flag "])

      assert_equal([[[2, "Ignored", "a flag"]], [1]], [unrun_of(found), switched(found)])
    end

    def test_an_unknown_name_in_a_comment_tag_is_named_at_the_templates_line
      written_template("app/a.html.erb", "<p>\n</p>\n<%", [:comment, "# pym permit Nonsense "], "%>\n")
      warnings = StringIO.new
      instrumented_templates(%w[app/a.html.erb], warnings:)

      assert_match(
        %r{\Aapp/a\.html\.erb:3: warning: "Nonsense" isn't the name of a language construct},
        warnings.string
      )
    end
  end
end
