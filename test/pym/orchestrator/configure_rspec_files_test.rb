# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks the `rspec.testFiles` option: that a file in each format and a flag
  # give it, that it holds nothing when it isn't given, and that Configure
  # refuses a value that is no list of file patterns inside the project's root.
  class ConfigureRSpecFilesTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    PATTERNS = ["spec/**/*_spec.rb", "plugins/*/spec/*_spec.rb"].freeze
    KDL_PATTERNS = '"spec/**/*_spec.rb" "plugins/*/spec/*_spec.rb"'
    OUTSIDE = "which is outside the project's root."
    private_constant(:KDL_PATTERNS, :OUTSIDE, :PATTERNS)

    def test_the_option_holds_nothing_when_it_is_not_given
      config = configure

      assert_nil(config.rspec_test_files)
      assert_empty(config.given)
    end

    def test_a_file_gives_it_under_rspec
      config = configure(kdl_config("rspec {\n  test-files #{KDL_PATTERNS}\n}\n"))

      assert_equal([PATTERNS, [:rspec_test_files]], [config.rspec_test_files, config.given])
    end

    def test_a_file_gives_it_as_a_dotted_name
      config = configure(kdl_config("rspec.test-files #{KDL_PATTERNS}\n"))

      assert_equal(PATTERNS, config.rspec_test_files)
    end

    def test_a_flag_gives_it_and_replaces_the_files_value
      flags = Orchestrator::CLI::Usage::CommandFlags.verify
      flags.parse(%w[--rspec.test-files plugins/*/spec/*_spec.rb])
      files = kdl_config(%(rspec {\n  test-files "spec/**/*_spec.rb"\n}\n))

      assert_equal(["plugins/*/spec/*_spec.rb"], configure(files, options: flags.options).rspec_test_files)
    end

    def test_an_alternative_in_braces_that_goes_above_the_root_is_an_error_that_names_the_pattern
      message = refusal({}, options: { "rspec.testFiles": ["{../shared,.}/spec/*_spec.rb"] })

      assert_includes(message, %(has the pattern "{../shared,.}/spec/*_spec.rb", ))
      assert_includes(message, OUTSIDE)
    end

    def test_a_pattern_above_the_root_is_an_error_that_names_it
      message = refusal({}, options: { "rspec.testFiles": ["../shared/spec/*_spec.rb"] })

      assert_equal(
        %("--rspec.test-files" on the command line has the pattern "../shared/spec/*_spec.rb", #{OUTSIDE}),
        message
      )
    end

    def test_a_pattern_that_starts_with_a_bang_and_goes_above_the_root_is_an_error_that_names_it
      message = refusal({}, options: { "rspec.testFiles": ["!../x/*_spec.rb"] })

      assert_equal(%("--rspec.test-files" on the command line has the pattern "!../x/*_spec.rb", #{OUTSIDE}), message)
    end

    def test_a_pattern_that_starts_with_a_bang_and_stays_inside_the_root_is_accepted
      patterns = ["spec/**/*_spec.rb", "!spec/fixtures/**/*"]

      assert_equal(patterns, configure({}, options: { "rspec.testFiles": patterns }).rspec_test_files)
    end

    def test_a_pattern_with_a_nul_byte_is_an_error_that_names_it
      message = refusal(kdl_config(%(rspec {\n  test-files "spec/\\u{0}x"\n}\n)))

      assert_equal(
        %("rspec.test-files" in .config/pym/config.kdl has the pattern "spec/\\u0000x", ) +
          "which holds a NUL byte, and no file name can.",
        message
      )
    end

    def test_a_pattern_that_is_not_valid_utf8_is_an_error_that_names_it_before_any_process_could_get_it
      message = refusal({}, options: { "rspec.testFiles": ["spec/\xFF_spec.rb"] })

      assert_equal(
        %("--rspec.test-files" on the command line has the value "spec/\\xFF_spec.rb", which isn't valid UTF-8.),
        message
      )
    end

    def test_a_pattern_whose_bytes_are_utf8_is_accepted_whatever_encoding_the_command_line_gave_it
      name = "spec/spéc_spec.rb"
      config = configure({}, options: { "rspec.testFiles": [name.b] })

      assert_equal([[name], [Encoding::UTF_8]], [config.rspec_test_files, config.rspec_test_files.map(&:encoding)])
    end

    def test_the_patterns_reach_a_project_process_only_when_the_test_runner_is_rspec
      given = { "rspec.testFiles": ["spec/*_spec.rb"] }
      words = [{ testRunner: "rspec", **given }, { testRunner: "minitest", **given }, { testRunner: "rspec" }]
        .map { |options| configure({}, options:).test_runner_recipe.words.last }

      assert_equal([%({"files":["spec/*_spec.rb"]}), "{}", "{}"], words)
    end
  end
end
