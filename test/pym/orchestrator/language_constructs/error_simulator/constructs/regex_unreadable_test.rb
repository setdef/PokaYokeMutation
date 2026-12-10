# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "prism"
require "pym/orchestrator/language_constructs/error_simulator/constructs/regex"
require "pym/orchestrator/language_constructs/error_simulator/walk"
require "pym/orchestrator/log"
require "stringio"
require_relative("../../../../../support/construct_errors_case")

module PokaYokeMutation
  # This class runs serially because its tests capture standard output and standard error, which every thread shares.
  class RegexUnreadableTest < Minitest::Test
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    include ConstructErrorsCase

    WARNING = %r{\Alib/a\.rb:(\d+): warning: pym can't read this regular expression, .+\n\z}
    private_constant(:WARNING)

    def construct_errors
      ErrorSimulator::Constructs::Regex
    end

    def walk(source)
      warnings = StringIO.new
      policy = ErrorSimulator::Policy.new(log: Orchestrator::Log.new(warnings))
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", Prism.parse(source))
      walk = ErrorSimulator::Walk.new(parsed, simulated_errors: [construct_errors], policy:)
      [walk.red_rabbits, warnings.string]
    end

    def test_refuses_a_pattern_that_regexp_parser_cannot_read
      error = assert_raises(ErrorSimulator::Patterns::Unreadable) { edits('Regexp.new("(")') }

      assert_match(
        /\Apym can't read this regular expression, so it doesn't make red rabbits from it: .+\.\z/,
        error.message
      )
    end

    def test_a_walk_writes_one_warning_with_the_file_and_the_line
      red_rabbits, err = walk("x = 1\nRegexp.new(\"(\")\n")

      assert_empty(red_rabbits)
      assert_equal(["2"], err.lines.map { |line| line[WARNING, 1] })
    end

    def test_a_walk_whose_log_is_standard_error_writes_its_warning_to_standard_error
      result = Prism.parse("Regexp.new(\"(\")\n")
      parsed = ErrorSimulator::ParsedFile.of("lib/a.rb", result)
      out, err = capture_io do
        policy = ErrorSimulator::Policy.new(log: Orchestrator::Log.new($stderr))
        ErrorSimulator::Walk.new(parsed, simulated_errors: [construct_errors], policy:).red_rabbits
      end

      assert_equal(["", ["1"]], [out, err.lines.map { |line| line[WARNING, 1] }])
    end

    def test_a_walk_given_a_stream_writes_nothing_to_standard_error
      _out, err = capture_io { walk("Regexp.new(\"(\")\n") }

      assert_empty(err)
    end

    def test_a_warning_shows_an_invalid_byte_of_the_pattern_as_an_escape
      _red_rabbits, err = walk("Regexp.new(\"\\xff^a\")\n")

      assert_predicate(err, :valid_encoding?)
      assert_includes(err, '\xFF')
    end

    def test_a_warning_shows_a_terminal_escape_character_of_the_pattern_as_an_escape
      _red_rabbits, err = walk("Regexp.new(\"\\e[31m(\")\n")

      refute_includes(err, "\e")
      assert_includes(err, '\e[31m(')
    end

    def test_a_walk_goes_on_to_the_other_patterns
      red_rabbits, err = walk("Regexp.new(\"(\")\n/^a/\nRegexp.new(\"[\")\n")

      assert_equal(["/a/", '/\Aa/'], red_rabbits.map(&:replacement))
      assert_equal(%w[1 3], err.lines.map { |line| line[WARNING, 1] })
    end

    def test_a_walk_writes_nothing_when_every_pattern_is_readable
      red_rabbits, err = walk("/^a/\n")

      assert_equal([2, ""], [red_rabbits.size, err])
    end
  end
end
