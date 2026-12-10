# frozen_string_literal: true

require_relative("../support/scope_files_project")
require_relative("../test_helper")
require "pym/project_process/test_runners/root"

module PokaYokeMutation
  # Checks that a symbolic link that leads to nothing, matched by a pattern,
  # stops the verification with a message that names the link, as a matched
  # link that leads outside the root does, for the patterns of `scope` and for
  # those of a test runner.
  class DanglingLinkTest < Minitest::Test
    parallelize_me!

    include ScopeFilesProject

    def setup
      super
      write("lib/a.rb")
      write("test/a_test.rb")
      File.symlink(File.join(@root, "no_such_file.rb"), File.join(@root, "lib", "dangling.rb"))
      File.symlink(File.join(@root, "no_such_test.rb"), File.join(@root, "test", "dangling_test.rb"))
    end

    def test_a_scope_pattern_that_matches_a_link_to_nothing_stops_the_run_naming_the_link
      message = refusal { selected("lib/*.rb") }

      assert_equal(
        "A pattern matches \"lib/dangling.rb\", a symbolic link that leads to nothing. " \
          "Leave the link out of the patterns, or make it lead to a file inside the root.",
        message
      )
    end

    def test_a_test_file_pattern_that_matches_a_link_to_nothing_stops_the_run_naming_the_link
      message = refusal { ProjectProcess::TestRunners::Root.new(@root).files(["test/*_test.rb"]) }

      assert_includes(message, %("test/dangling_test.rb", a symbolic link that leads to nothing))
    end

    def test_the_files_that_remain_are_in_scope_when_a_scope_pattern_leaves_the_link_out
      assert_equal(%w[lib/a.rb], selected("lib/*.rb", "!lib/dangling.rb"))
    end

    def test_the_files_that_a_pattern_matches_are_selected_when_none_is_a_link_to_nothing
      assert_equal(%w[lib/a.rb], selected("lib/a.rb"))
    end

    def test_a_link_to_a_folder_that_isnt_there_is_a_link_to_nothing_too
      File.symlink(File.join(@root, "no_such_folder"), File.join(@root, "lib", "folder"))

      assert_includes(refusal { selected("lib/folder") }, %("lib/folder", a symbolic link that leads to nothing))
    end

    def test_a_link_that_loops_is_a_link_to_nothing_too
      File.symlink("loop.rb", File.join(@root, "lib", "loop.rb"))

      assert_includes(refusal { selected("lib/loop.rb") }, %("lib/loop.rb", a symbolic link that leads to nothing))
    end

    def test_a_test_file_pattern_that_matches_a_link_that_loops_stops_the_run_naming_the_link
      File.symlink("loop_test.rb", File.join(@root, "test", "loop_test.rb"))
      message = refusal { ProjectProcess::TestRunners::Root.new(@root).files(["test/loop_test.rb"]) }

      assert_includes(message, %("test/loop_test.rb", a symbolic link that leads to nothing))
    end

    def test_a_file_that_is_gone_when_its_real_path_is_read_raises_what_the_system_raised
      boundary = SharedKernel::Generic::ProjectPaths::Boundary.new(@root)

      assert_raises(Errno::ENOENT) { boundary.keep_inside(["lib/gone.rb"]) }
    end
  end
end
