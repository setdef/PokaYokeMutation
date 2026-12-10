# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")
require "pym/orchestrator/cli/usage/command_flags"

module PokaYokeMutation
  # Checks the `minitest.testFiles` option: that a file in each format and a
  # flag give it, that it holds nothing when it isn't given, and that Configure
  # refuses a value that is no list of file patterns inside the project's root.
  class ConfigureMinitestFilesTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    PATTERNS = ["test/**/*_test.rb", "plugins/*/test/*_test.rb"].freeze
    KDL_PATTERNS = '"test/**/*_test.rb" "plugins/*/test/*_test.rb"'
    private_constant(:KDL_PATTERNS)
    OUTSIDE = "which is outside the project's root."
    private_constant(:PATTERNS, :OUTSIDE)

    def test_the_option_holds_nothing_when_it_is_not_given
      config = configure

      assert_nil(config.minitest_test_files)
      assert_empty(config.given)
    end

    def test_a_file_gives_it_under_minitest
      config = configure(kdl_config("minitest {\n  test-files #{KDL_PATTERNS}\n}\n"))

      assert_equal([PATTERNS, [:minitest_test_files]], [config.minitest_test_files, config.given])
    end

    def test_a_file_gives_it_as_a_dotted_name
      config = configure(kdl_config("minitest.test-files #{KDL_PATTERNS}\n"))

      assert_equal(PATTERNS, config.minitest_test_files)
    end

    def test_a_flag_gives_it_and_replaces_the_files_value
      flags = Orchestrator::CLI::Usage::CommandFlags.verify
      flags.parse(%w[--minitest.test-files plugins/*/test/*_test.rb])
      files = kdl_config(%(minitest {\n  test-files "test/**/*_test.rb"\n}\n))

      assert_equal(["plugins/*/test/*_test.rb"], configure(files, options: flags.options).minitest_test_files)
    end

    def test_an_alternative_in_braces_that_goes_above_the_root_is_an_error_that_names_the_pattern
      message = refusal({}, options: { "minitest.testFiles": ["{../shared,.}/test/*_test.rb"] })

      assert_includes(message, %(has the pattern "{../shared,.}/test/*_test.rb", ))
      assert_includes(message, OUTSIDE)
    end

    def test_a_pattern_above_the_root_is_an_error_that_names_it
      message = refusal({}, options: { "minitest.testFiles": ["../shared/test/*_test.rb"] })

      assert_equal(
        %("--minitest.test-files" on the command line has the pattern "../shared/test/*_test.rb", #{OUTSIDE}),
        message
      )
    end

    def test_a_pattern_that_starts_with_a_bang_and_goes_above_the_root_is_an_error_that_names_it
      message = refusal({}, options: { "minitest.testFiles": ["!../x/*_test.rb"] })

      assert_equal(
        %("--minitest.test-files" on the command line has the pattern "!../x/*_test.rb", #{OUTSIDE}),
        message
      )
    end

    def test_a_pattern_that_starts_with_a_bang_and_stays_inside_the_root_is_accepted
      patterns = ["test/**/*_test.rb", "!test/fixtures/**/*"]

      assert_equal(patterns, configure({}, options: { "minitest.testFiles": patterns }).minitest_test_files)
    end

    def test_a_pattern_with_a_nul_byte_is_an_error_that_names_it
      message = refusal(kdl_config(%(minitest {\n  test-files "test/\\u{0}x"\n}\n)))

      assert_equal(
        %("minitest.test-files" in .config/pym/config.kdl has the pattern "test/\\u0000x", ) +
          "which holds a NUL byte, and no file name can.",
        message
      )
    end

    def test_a_pattern_that_is_not_valid_utf8_is_an_error_that_names_it_before_any_process_could_get_it
      message = refusal({}, options: { "minitest.testFiles": ["test/\xFF_test.rb"] })

      assert_equal(
        %("--minitest.test-files" on the command line has the value "test/\\xFF_test.rb", which isn't valid UTF-8.),
        message
      )
    end

    def test_a_pattern_whose_bytes_are_utf8_is_accepted_whatever_encoding_the_command_line_gave_it
      name = "test/t\u00e9st_test.rb"
      config = configure({}, options: { "minitest.testFiles": [name.b] })

      assert_equal(
        [[name], [Encoding::UTF_8], %({"files":["#{name}"]})],
        [config.minitest_test_files, config.minitest_test_files.map(&:encoding), config.test_runner_recipe.words.last]
      )
    end
  end
end
