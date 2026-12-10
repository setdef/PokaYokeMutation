# frozen_string_literal: true

require_relative("../../../../support/program_files")
require "pym/shared_kernel/verification/project/ruby"
require "pym/shared_kernel/verification/project/ruby_error"
require "rbconfig"

module PokaYokeMutation
  # Which Ruby runs the project's code: the one that runs the pym command,
  # or the one that a launcher names in the command's environment.
  class RubyTest < Minitest::Test
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    private_constant(:ProjectRuby)

    parallelize_me!

    include ProgramFiles

    VERSION = { ProjectRuby::VERSION_VARIABLE => "4.0.2" }.freeze
    BLANKS = [" ", "\t", " \n "].freeze
    ONE_OF_THE_TWO = "%<set>s is set, but %<unset>s is unset, empty, or only whitespace. " \
      "The two hold the path and the version of the Ruby that runs your project's poka-yokes. Set both, or neither."
    private_constant(:VERSION, :BLANKS, :ONE_OF_THE_TWO)

    def test_the_projects_ruby_is_the_ruby_that_runs_the_command
      assert_equal(ProjectRuby.new(path: RbConfig.ruby, version: RUBY_VERSION), ProjectRuby.running)
    end

    def test_names_itself_in_the_variables_that_it_is_read_from
      with_paths do |paths|
        ruby = ProjectRuby.new(path: paths.executable, version: "4.0.2")

        assert_equal(ruby, ProjectRuby.of(ruby.environment))
      end
    end

    def test_the_projects_ruby_is_the_one_that_the_launcher_names
      with_paths do |paths|
        expected = ProjectRuby.new(path: paths.executable, version: "4.0.2")

        assert_equal(expected, ProjectRuby.of(named(paths.executable)))
      end
    end

    def test_a_path_that_isnt_absolute_is_made_absolute_so_that_it_means_the_same_in_any_folder
      with_paths do |paths|
        detour = File.join(File.dirname(paths.executable), "folder", "..", File.basename(paths.executable))

        assert_equal(paths.executable, ProjectRuby.of(named(detour)).path)
      end
    end

    def test_an_environment_that_names_no_ruby_gives_the_ruby_that_runs_the_command
      assert_equal(ProjectRuby.running, ProjectRuby.of({ PATH: "/usr/bin" }.transform_keys(&:to_s)))
    end

    def test_an_environment_with_empty_values_names_no_ruby
      assert_equal(ProjectRuby.running, ProjectRuby.of(named("").merge(ProjectRuby::VERSION_VARIABLE => "")))
    end

    def test_an_environment_with_values_of_only_whitespace_names_no_ruby
      assert_equal(ProjectRuby.running, ProjectRuby.of(named(" \t").merge(ProjectRuby::VERSION_VARIABLE => " ")))
    end

    def test_a_path_without_a_version_raises_an_error_that_says_which_is_set_and_which_is_not
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.executable).except(*VERSION.keys)) }

        assert_equal(
          format(ONE_OF_THE_TWO, set: ProjectRuby::PATH_VARIABLE, unset: ProjectRuby::VERSION_VARIABLE),
          error.message
        )
      end
    end

    def test_a_version_without_a_path_raises_an_error_that_says_which_is_set_and_which_is_not
      error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(VERSION) }

      assert_equal(
        format(ONE_OF_THE_TWO, set: ProjectRuby::VERSION_VARIABLE, unset: ProjectRuby::PATH_VARIABLE),
        error.message
      )
    end

    def test_an_empty_value_counts_as_unset
      with_paths do |paths|
        [named(""), named(paths.executable).merge(ProjectRuby::VERSION_VARIABLE => "")].each do |env|
          assert_raises(SharedKernel::Verification::Project::RubyError, env.inspect) { ProjectRuby.of(env) }
        end
      end
    end

    def test_a_value_of_only_whitespace_counts_as_unset
      with_paths do |paths|
        BLANKS.each do |blank|
          [named(blank), named(paths.executable).merge(ProjectRuby::VERSION_VARIABLE => blank)].each do |env|
            assert_raises(SharedKernel::Verification::Project::RubyError, env.inspect) { ProjectRuby.of(env) }
          end
        end
      end
    end

    private def named(path)
      VERSION.merge(ProjectRuby::PATH_VARIABLE => path)
    end
  end
end
