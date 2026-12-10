# frozen_string_literal: true

require_relative("../support/scope_files_project")
require_relative("../support/unreadable_file")
require_relative("../test_helper")
require "minitest/mock"
require "pym/project_process/test_runners/root"

module PokaYokeMutation
  # Checks that a file that a pattern matches and that the account running the
  # command has no permission to read stops the verification with a message
  # that names the file, as a matched link that leads outside the root or to
  # nothing does, for the patterns of `scope` and for those of a test runner.
  #
  # This class runs serially because its tests replace `File.realpath`, which every thread shares.
  class UnreadableFileTest < Minitest::Test
    include ScopeFilesProject
    include UnreadableFile::GivenBack

    def setup
      super
      write("lib/a.rb")
      write("lib/secret.rb")
      write("test/a_test.rb")
      write("test/secret_test.rb")
      make_unreadable(File.join(@root, "lib", "secret.rb"))
      make_unreadable(File.join(@root, "test", "secret_test.rb"))
    end

    def test_a_scope_pattern_that_matches_an_unreadable_file_stops_the_run_naming_the_file
      assert_equal(
        "A pattern matches \"lib/secret.rb\", a file that the account running this command has no permission to " \
          "read. Leave the file out of the patterns, or give that account permission to read it.",
        refusal { selected("lib/*.rb") }
      )
    end

    def test_a_test_file_pattern_that_matches_an_unreadable_file_stops_the_run_naming_the_file
      message = refusal { ProjectProcess::TestRunners::Root.new(@root).files(["test/*_test.rb"]) }

      assert_includes(message, %("test/secret_test.rb", a file that the account running this command has no permission))
    end

    # A link to a file that the account can't read is still a file that it can't read, whatever the system says of
    # the link: on Windows, File.file? says false for it and File.exist? says true.
    def test_a_scope_pattern_that_matches_a_link_to_an_unreadable_file_stops_the_run_naming_the_link
      File.symlink(File.join(@root, "lib", "secret.rb"), File.join(@root, "lib", "link.rb"))

      assert_includes(
        refusal do
          selected("lib/link.rb")
        end,
        %("lib/link.rb", a file that the account running this command)
      )
    end

    def test_a_test_file_pattern_that_matches_a_link_to_an_unreadable_file_stops_the_run_naming_the_link
      File.symlink(File.join(@root, "test", "secret_test.rb"), File.join(@root, "test", "link_test.rb"))
      message = refusal { ProjectProcess::TestRunners::Root.new(@root).files(["test/link_test.rb"]) }

      assert_includes(message, %("test/link_test.rb", a file that the account running this command))
    end

    def test_the_files_that_remain_are_in_scope_when_a_scope_pattern_leaves_the_link_to_an_unreadable_file_out
      File.symlink(File.join(@root, "lib", "secret.rb"), File.join(@root, "lib", "link.rb"))

      assert_equal(%w[lib/a.rb], selected("lib/a.rb", "lib/link.rb", "!lib/link.rb"))
    end

    def test_the_files_that_remain_are_in_scope_when_a_scope_pattern_leaves_the_unreadable_file_out
      assert_equal(%w[lib/a.rb], selected("lib/*.rb", "!lib/secret.rb"))
    end

    def test_the_files_that_a_pattern_matches_are_selected_when_each_is_readable
      assert_equal(%w[lib/a.rb], selected("lib/a.rb"))
    end

    def test_a_folder_that_a_poka_yoke_pattern_matches_is_no_unreadable_file
      folder = File.join(File.expand_path(@root), "test")

      assert_equal([folder], ProjectProcess::TestRunners::Root.new(@root).files(["test"]))
    end

    # A folder that the account can't search hides the files in it from `File.file?`, and `File.realpath` raises.
    def test_a_file_in_a_folder_that_the_account_cant_search_is_a_file_it_cant_read
      real = File.method(:realpath)
      searching = -> (path, *rest) { path.end_with?("a.rb") ? raise(Errno::EACCES, path) : real.call(path, *rest) }
      message = File.stub(:realpath, searching) { refusal { selected("lib/a.rb") } }

      assert_includes(message, %("lib/a.rb", a file that the account running this command has no permission))
    end
  end
end
