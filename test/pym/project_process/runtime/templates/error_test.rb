# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/templates/error"

module PokaYokeMutation
  # Checks the message of the error for templates that rendered without their
  # instrumented text.
  class TemplatesErrorTest < Minitest::Test
    parallelize_me!

    SHOW = "/app/views/show.html.erb"
    EDIT = "/app/views/edit.html.erb"
    private_constant(:EDIT, :SHOW)

    def test_a_template_compiled_from_its_text_is_named_with_where
      lines = ProjectProcess::Runtime::Templates::Error.new({ SHOW => "/gems/temple/engine.rb:12" }, {}).message.lines
      expected = [
        "An engine rendered these templates from their text and not from their instrumented text, " \
          "so pym can't simulate errors in them:\n",
        "  /app/views/show.html.erb, compiled at /gems/temple/engine.rb:12\n",
        "Render each of them through ERB, Erubi, Herb, Tilt, or ActionView, " \
          "or leave it out of scope with a pattern that starts with \"!\".",
      ]

      assert_equal(expected, lines)
    end

    def test_templates_that_share_a_text_are_named_together_with_the_library
      error = ProjectProcess::Runtime::Templates::Error.new({}, { [SHOW, EDIT] => "ERB.new" })

      assert_equal(
        "These templates have the same text, and a library rendered it without saying which file it read, " \
          "so pym can't tell which of them the library rendered, or simulate errors in them when it renders them:",
        error.message.lines(chomp: true).first
      )

      assert_equal(
        "  /app/views/show.html.erb and /app/views/edit.html.erb, by ERB.new",
        error.message.lines(chomp: true)[1]
      )
    end

    def test_both_kinds_are_in_one_message
      error = ProjectProcess::Runtime::Templates::Error.new({ SHOW => "-e:4" }, { [SHOW, EDIT] => "ERB.new" })

      assert_equal(6, error.message.lines.size)
    end

    # A library's name is the name of a class that the project may have made.
    def test_a_library_name_with_a_control_character_is_shown_escaped
      error = ProjectProcess::Runtime::Templates::Error.new({}, { [SHOW, EDIT] => "Fake\e[2JERB.new" })

      assert_equal("  #{SHOW} and #{EDIT}, by Fake\\x1B[2JERB.new", error.message.lines(chomp: true)[1])
    end

    def test_a_path_that_is_not_valid_utf8_is_shown_escaped
      error = ProjectProcess::Runtime::Templates::Error.new({ "/app/views/caf\xE9.erb".b => "-e:4" }, {})

      assert_includes(error.message, "caf\\xE9.erb")
    end
  end
end
