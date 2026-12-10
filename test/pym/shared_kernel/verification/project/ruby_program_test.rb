# frozen_string_literal: true

require_relative("../../../../support/program_files")
require_relative("../../../../support/unreadable_file")
require "fileutils"
require "pym/shared_kernel/verification/project/ruby"
require "pym/shared_kernel/verification/project/ruby_error"

module PokaYokeMutation
  # Which paths of the project's Ruby are a program that can start, and what
  # the error says for a path that isn't one.
  class RubyProgramTest < Minitest::Test
    ProjectRuby = SharedKernel::Verification::Project::Ruby
    private_constant(:ProjectRuby)

    parallelize_me!

    include ProgramFiles
    include UnreadableFile::GivenBack

    VERSION = { ProjectRuby::VERSION_VARIABLE => "4.0.2" }.freeze
    NOT_A_PROGRAM = "PYM_PROJECT_RUBY holds \"%<path>s\", but no executable file is at that path. " \
      "Set it to the path of the Ruby program that runs your project's poka-yokes, " \
      "not a command to look up on the PATH, or unset it and PYM_PROJECT_RUBY_VERSION."
    private_constant(:VERSION, :NOT_A_PROGRAM)

    def test_a_path_that_holds_nothing_raises_an_error_that_says_the_variable_and_the_path
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.missing)) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.missing), error.message)
      end
    end

    def test_a_folder_is_not_a_program
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.folder)) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.folder), error.message)
      end
    end

    def test_a_file_that_cant_be_started_is_not_a_program
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.plain)) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.plain), error.message)
      end
    end

    def test_a_launcher_with_no_exe_in_its_name_is_not_a_program_where_the_execute_bit_decides
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.launcher), windows: false) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.launcher), error.message)
      end
    end

    def test_a_launcher_with_no_exe_in_its_name_is_a_program_where_windows_starts_it
      with_paths do |paths|
        assert_equal(paths.launcher, ProjectRuby.of(named(paths.launcher), windows: true).path)
      end
    end

    def test_a_file_that_does_not_begin_as_a_windows_program_is_not_a_program_on_windows
      with_paths do |paths|
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.plain), windows: true) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.plain), error.message)
      end
    end

    def test_a_launcher_that_cant_be_read_is_not_a_program_on_windows
      with_paths do |paths|
        make_unreadable(paths.launcher)
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(paths.launcher), windows: true) }

        assert_equal(format(NOT_A_PROGRAM, path: paths.launcher), error.message)
      end
    end

    def test_a_command_to_look_up_on_the_path_is_not_a_program
      error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named("pym-no-such-ruby")) }

      assert_equal(format(NOT_A_PROGRAM, path: "pym-no-such-ruby"), error.message)
    end

    def test_a_value_with_bytes_that_are_not_utf8_is_a_value_and_not_a_blank
      with_paths do |paths|
        ruby = ProjectRuby.of(named(paths.executable).merge(ProjectRuby::VERSION_VARIABLE => "4.0.\xFF"))

        assert_equal("4.0.\xFF".b, ruby.version.b)
      end
    end

    def test_a_path_with_bytes_that_are_not_utf8_where_nothing_is_raises_an_error_that_says_the_path
      path = "/pym-no-such-folder/ruby\xFF"
      error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(path)) }

      assert_equal(format(NOT_A_PROGRAM, path:).b, error.message.b)
    end

    def test_a_path_that_is_a_link_to_a_program_is_a_program_and_stays_the_link
      with_paths do |paths|
        link = File.join(File.dirname(paths.executable), "link.exe")
        File.symlink(paths.executable, link)

        assert_equal(link, ProjectRuby.of(named(link)).path)
      end
    end

    def test_a_path_with_a_space_in_it_is_a_program
      with_paths do |paths|
        spaced = File.join(File.dirname(paths.executable), "a folder")
        FileUtils.mkdir_p(spaced)
        program = File.join(spaced, "ruby.exe")
        FileUtils.cp(paths.executable, program)
        File.chmod(0o755, program)

        assert_equal(program, ProjectRuby.of(named(program)).path)
      end
    end

    def test_a_path_with_a_space_around_it_is_read_as_written_and_is_no_program
      with_paths do |paths|
        padded = " #{paths.executable} "
        error = assert_raises(SharedKernel::Verification::Project::RubyError) { ProjectRuby.of(named(padded)) }

        assert_equal(format(NOT_A_PROGRAM, path: padded), error.message)
      end
    end

    private def named(path)
      VERSION.merge(ProjectRuby::PATH_VARIABLE => path)
    end
  end
end
