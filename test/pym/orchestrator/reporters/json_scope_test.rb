# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/reporters/json_scope"
require "pym/shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  # Checks that a verification with a reporter that writes JSON refuses a file whose
  # name isn't valid UTF-8, as a name on Linux may not be. Only Linux can make such a
  # file, so a stand-in for Orchestrator::Scope::Files gives the files that the patterns match.
  class ReportersJsonScopeTest < Minitest::Test
    parallelize_me!

    BROKEN = "lib/caf\xE9.rb".b
    private_constant(:BROKEN)

    # Stands in for the class Orchestrator::Scope::Files: records what it is asked to find, and
    # finds the paths it was given.
    class Found
      attr_reader :asked

      def initialize(paths)
        @paths = paths
        @asked = []
      end

      def new(root, patterns)
        @asked << [root, patterns]
        self
      end

      def to_a
        @paths
      end
    end

    def refuse(reporters, *paths, found: Found.new(paths), **)
      config = Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", reporters:, **)
      Orchestrator::Reporters::JsonScope.new(config, "/app", files: found).refuse
    end

    def test_the_json_reporter_refuses_the_first_file_whose_name_is_not_utf8_with_one_line_that_gives_it
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { refuse(%w[clear-text json], "lib/a.rb", BROKEN, "lib/d\xFF.rb".b) }

      assert_equal(
        %(The json reporter can't write the file "lib/caf\\xE9.rb", because JSON holds only UTF-8 text ) +
          "and the file's name isn't. Leave the file out of scope, or take json out of reporters.",
        error.message
      )
    end

    # A single quote is spelled as a backslash is, and is a letter of a file name
    # on every system, where Windows takes a backslash for a separator.
    def test_the_json_reporter_spells_a_newline_and_a_single_quote_in_the_name_as_shown
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { refuse(%w[json], "lib/caf\xE9\n'x.rb".b) }

      assert_includes(error.message, %(the file "lib/caf\\xE9\\x0A\\'x.rb", because))
    end

    def test_the_html_reporter_refuses_such_a_file_and_names_itself
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { refuse(%w[html clear-text], BROKEN) }

      assert_equal(
        %(The html reporter can't write the file "lib/caf\\xE9.rb", because JSON holds only UTF-8 text ) +
          "and the file's name isn't. Leave the file out of scope, or take html out of reporters.",
        error.message
      )
    end

    def test_the_dashboard_reporter_refuses_such_a_file_and_names_itself_when_it_sends_the_whole_report
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { refuse(%w[dashboard clear-text], BROKEN) }

      assert_equal(
        %(The dashboard reporter can't write the file "lib/caf\\xE9.rb", because JSON holds only UTF-8 text and the ) +
          "file's name isn't. Leave the file out of scope, or take dashboard out of reporters.",
        error.message
      )
    end

    def test_the_dashboard_reporter_takes_such_a_file_when_it_sends_only_the_score
      assert_nil(refuse(%w[dashboard], BROKEN, dashboard_report_type: "mutationScore"))
    end

    def test_the_first_reporter_of_the_list_that_writes_the_names_is_the_one_the_message_names
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { refuse(%w[dashboard json], BROKEN) }

      assert_includes(error.message, "The dashboard reporter can't write")
    end

    def test_the_json_reporter_takes_files_whose_names_are_valid_utf8
      assert_nil(refuse(%w[json], "lib/a.rb", "lib/café.rb"))
    end

    def test_a_run_without_a_reporter_that_writes_the_names_takes_such_a_file
      assert_nil(refuse(%w[clear-text progress], BROKEN))
    end

    def test_the_files_checked_are_those_of_the_root_and_the_patterns
      found = Found.new([])
      refuse(%w[json], found:)

      assert_equal([["/app", %w[lib/**/*.rb]]], found.asked)
    end

    def test_a_run_without_a_reporter_that_writes_the_names_finds_no_file
      found = Found.new([])
      refuse(%w[clear-text], found:)

      assert_empty(found.asked)
    end
  end
end
