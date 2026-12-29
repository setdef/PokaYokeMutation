# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/program_files")
require "pym/shared_kernel/verification/project/ruby"
require "rbconfig"

module PokaYokeMutation
  # Which commands read the variables that name the project's Ruby: only the
  # commands that run the project's tests, so a mistake in them never stops
  # a command that doesn't.
  class CLIProjectRubyVariablesTest < Minitest::Test
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    private_constant(:ProjectRuby)

    parallelize_me!

    include CLIProject

    include ProgramFiles

    PATH = { ProjectRuby::PATH_VARIABLE => RbConfig.ruby }.freeze
    # The PATH of the command, whose first folder is that of its Ruby.
    SEARCH_PATH = { PATH: ([RbConfig::CONFIG["bindir"]] * 2).join(File::PATH_SEPARATOR) }.transform_keys(&:to_s).freeze
    VERSION = { ProjectRuby::VERSION_VARIABLE => "4.0.2" }.freeze
    ONE_OF_THE_TWO = [
      PATH,
      VERSION,
      PATH.merge(ProjectRuby::VERSION_VARIABLE => ""),
      VERSION.merge(ProjectRuby::PATH_VARIABLE => ""),
      PATH.merge(ProjectRuby::VERSION_VARIABLE => " \t"),
      VERSION.merge(ProjectRuby::PATH_VARIABLE => " \t"),
    ].freeze
    MESSAGE = "%<set>s is set, but %<unset>s is unset, empty, or only whitespace. " \
      "The two hold the path and the version of the Ruby that runs your project's poka-yokes. " \
      "Set both, or neither.\n"
    PATH_ALONE = format(MESSAGE, set: ProjectRuby::PATH_VARIABLE, unset: ProjectRuby::VERSION_VARIABLE)
    VERSION_ALONE = format(MESSAGE, set: ProjectRuby::VERSION_VARIABLE, unset: ProjectRuby::PATH_VARIABLE)
    NOT_A_PROGRAM = "PYM_PROJECT_RUBY holds \"%<path>s\", but no executable file is at that path. " \
      "Set it to the path of the Ruby program that runs your project's poka-yokes, " \
      "not a command to look up on the PATH, or unset it and PYM_PROJECT_RUBY_VERSION.\n"
    private_constant(:PATH, :SEARCH_PATH, :VERSION, :ONE_OF_THE_TWO)
    private_constant(:MESSAGE, :PATH_ALONE, :VERSION_ALONE, :NOT_A_PROGRAM)

    def test_the_version_is_written_when_only_one_variable_has_a_value
      assert_equal([[0, ""]] * 6, ending_of(%w[--version]))
    end

    def test_help_is_written_when_only_one_variable_has_a_value
      assert_equal([[0, ""]] * 6, ending_of(%w[help]))
    end

    def test_the_help_of_run_is_written_when_only_one_variable_has_a_value
      assert_equal([[0, ""]] * 6, ending_of(%w[help verify]))
    end

    def test_init_writes_its_file_when_only_one_variable_has_a_value
      assert_equal([[0, ""]] * 6, ending_of(%w[init --no-input]))
    end

    def test_run_stops_with_status_2_and_says_which_variable_is_missing_when_only_one_has_a_value
      assert_equal([[2, "", PATH_ALONE], [2, "", VERSION_ALONE]] * 3, stopped_by(%w[verify]))
    end

    def test_serve_stops_with_status_2_and_says_which_variable_is_missing_when_only_one_has_a_value
      assert_equal([[2, "", PATH_ALONE], [2, "", VERSION_ALONE]] * 3, stopped_by(%w[serve stdio]))
    end

    def test_run_stops_with_status_2_and_says_the_path_when_no_executable_file_is_there
      with_paths { |paths| assert_equal(plain_messages(paths), stopped_without_a_program(%w[verify], paths)) }
    end

    def test_serve_stops_with_status_2_and_says_the_path_when_no_executable_file_is_there
      with_paths { |paths| assert_equal(plain_messages(paths), stopped_without_a_program(%w[serve stdio], paths)) }
    end

    def test_serve_runs_when_both_variables_have_values
      assert_equal(0, pym("serve", "stdio", env: PATH.merge(VERSION), pipeline: nil).status)
    end

    def test_serve_runs_when_neither_variable_has_a_value
      assert_equal(0, pym("serve", "stdio", env: SEARCH_PATH, pipeline: nil).status)
    end

    def test_serve_runs_when_both_variables_have_only_whitespace
      env = { ProjectRuby::PATH_VARIABLE => " ", ProjectRuby::VERSION_VARIABLE => "\t", **SEARCH_PATH }

      assert_equal(0, pym("serve", "stdio", env:, pipeline: nil).status)
    end

    def test_serve_runs_when_both_variables_are_empty
      env = { ProjectRuby::PATH_VARIABLE => "", ProjectRuby::VERSION_VARIABLE => "", **SEARCH_PATH }

      assert_equal(0, pym("serve", "stdio", env:, pipeline: nil).status)
    end

    def test_run_and_serve_stop_with_status_2_when_neither_variable_has_a_value_and_the_path_finds_no_ruby
      endings = [%w[verify], %w[serve stdio]].map do |words|
        outcome = pym(*words, pipeline: nil)
        [outcome.status, outcome.out, outcome.err]
      end

      assert_equal([[2, "", "#{SharedKernel::Verification::Project::RubyError.not_found.message}\n"]] * 2, endings)
    end

    # What the command says for each path where no executable file is.
    private def plain_messages(paths)
      unfit(paths).map { |path| [2, "", format(NOT_A_PROGRAM, path:)] }
    end

    private def stopped_without_a_program(words, paths)
      unfit(paths).map do |path|
        outcome = pym(*words, env: VERSION.merge(ProjectRuby::PATH_VARIABLE => path), pipeline: nil)
        [outcome.status, outcome.out, outcome.err]
      end
    end

    # A path that holds nothing, a folder, and a file that can't be started.
    private def unfit(paths)
      [paths.missing, paths.folder, paths.plain]
    end

    # The status, standard output, and standard error of the command, for each
    # way that only one of the two variables has a value, as `ending_of`
    # orders them.
    private def stopped_by(words)
      ONE_OF_THE_TWO.map do |env|
        outcome = pym(*words, env:, pipeline: nil)
        [outcome.status, outcome.out, outcome.err]
      end
    end

    # The status and standard error of the command, for each way that only one
    # of the two variables has a value.
    private def ending_of(words)
      ONE_OF_THE_TWO.map do |env|
        outcome = pym(*words, env:, pipeline: nil)
        [outcome.status, outcome.err]
      end
    end
  end
end
