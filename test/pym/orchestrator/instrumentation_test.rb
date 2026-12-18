# frozen_string_literal: true

require_relative("../../support/fake_construct_errors")
require_relative("../../support/instrumentation_project")
require_relative("../../test_helper")
require "pym/orchestrator/language_constructs/error_simulator/edit"
require "stringio"

module PokaYokeMutation
  # Checks the stages that parse each file, find its red rabbits, and
  # instrument it, in a project of its own, for Ruby files.
  #
  # This class runs serially because its tests capture standard output and standard error, which every thread shares.
  class InstrumentationTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    include InstrumentationProject

    # Makes a red rabbit of every `+` that the instrumenter can't parse.
    BROKEN = FakeConstructErrors.new("ArithmeticOperator") do |node, _ancestors|
      next [] unless node.is_a?(Prism::CallNode) && node.name == :+

      [ErrorSimulator::Edit.over(node.location, "a +")]
    end
    # Makes a red rabbit of every regexp literal whose text has no form on one line.
    MULTILINE = FakeConstructErrors.new("RegexLiteral") do |node, _ancestors|
      node.is_a?(Prism::RegularExpressionNode) ? [ErrorSimulator::Edit.over(node.location, "/c\nb/x")] : []
    end

    NO_SWITCH = "pym can't build this red rabbit into your code at this place, so it can't run it through " \
      "your poka-yokes."
    NO_ONE_LINE = "pym can't write this red rabbit's change on one line, so it can't run the red rabbit through " \
      "your poka-yokes."
    private_constant(:BROKEN, :MULTILINE, :NO_SWITCH, :NO_ONE_LINE)

    def unrun_of(found)
      found.unrun.map { |result| [result.red_rabbit.id, result.status, result.status_reason] }
    end

    def test_a_warning_about_a_file_goes_to_the_stream_it_was_given
      write("lib/odd.rb", "# pym permit next-line Nope\nx = 1\nRegexp.new(\"(\")\n")
      warnings = StringIO.new
      _out, err = capture_io { instrumented(%w[lib/odd.rb], simulated_errors: [ErrorSimulator::Constructs::Regex], warnings:) }

      assert_equal(["", %w[lib/odd.rb:1 lib/odd.rb:3]], [err, warnings.string.lines.map { |line| line[/\A[^:]+:\d+/] }])
    end

    def test_each_red_rabbit_has_an_id_of_its_own_across_the_files_and_names_its_file_from_the_root
      red_rabbits = instrumented.red_rabbits

      assert_equal(
        [[1, "lib/cart.rb", "a - b"], [2, "lib/flag.rb", "false"]],
        red_rabbits.map { |red_rabbit| [red_rabbit.id, red_rabbit.file, red_rabbit.replacement] }
      )
    end

    def test_each_file_has_its_instrumented_source_under_its_absolute_path
      sources = instrumented.cached.sources

      assert_equal([File.join(@root, "lib/cart.rb"), File.join(@root, "lib/flag.rb")], sources.keys)
      switch = "::PokaYokeMutation::Active.id == 2 ? (::PokaYokeMutation::Active.ran; (false))"

      assert_includes(sources[File.join(@root, "lib/flag.rb")], switch)
    end

    def test_each_file_has_its_text_as_read_under_its_name_from_the_root
      texts = instrumented.texts

      assert_equal(["lib/cart.rb", "lib/flag.rb"], texts.keys)
      assert_equal(["def total(a, b) = a + b\n", "def on = true\n"], texts.values)
    end

    def test_the_event_of_the_files_read_holds_those_texts
      found = instrumented

      assert_equal(Orchestrator::Events::SourcesRead.new(texts: found.texts), found.read)
    end

    def test_a_red_rabbit_that_is_not_valid_ruby_gets_no_switch_and_the_status_compile_error
      found = instrumented(["lib/cart.rb"], simulated_errors: [BROKEN])

      assert_empty(found.red_rabbits)
      assert_equal(
        [[1, "CompileError", nil]],
        found.unrun.map { |result| [result.red_rabbit.id, result.status, result.poka_yokes_completed] }
      )
      assert_equal("def total(a, b) = a + b\n", found.cached.sources.values.first)
    end

    def test_a_red_rabbit_with_no_place_for_a_switch_gets_no_switch_and_the_status_ignored_with_its_reason
      write("lib/boot.rb", "BEGIN { $b = 1 + 2 }\n")
      found = instrumented(["lib/boot.rb"])

      assert_empty(found.red_rabbits)
      assert_equal([[1, "Ignored", NO_SWITCH]], unrun_of(found))
    end

    def test_a_red_rabbit_with_no_one_line_form_gets_no_switch_and_the_status_ignored_with_its_reason
      write("lib/pattern.rb", "def pattern = /a\nb/x\n")
      found = instrumented(["lib/pattern.rb"], simulated_errors: [MULTILINE])

      assert_equal([[1, "Ignored", NO_ONE_LINE]], unrun_of(found))
    end

    def test_no_file_gives_no_red_rabbit_and_no_source
      found = instrumented([])

      assert_equal([[], {}, []], [found.red_rabbits, found.cached.sources, found.unrun])
    end
  end
end
