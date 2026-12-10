# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/project_process/test_runners/root"
require "pym/shared_kernel/generic/unsupported_error"
require "tmpdir"

module PokaYokeMutation
  # Checks that no test pattern gives a test runner a file outside the project's
  # root: not by an alternative in braces, not by a symbolic link, and not by
  # an absolute path. The project is a folder inside a folder that also holds the
  # files outside it.
  class RootOutsideTest < Minitest::Test
    parallelize_me!

    Root = ProjectProcess::TestRunners::Root
    private_constant(:Root)

    def setup
      @parent = Dir.mktmpdir("pym-root-outside-")
      @root = File.join(@parent, "project")
      @outside = File.join(@parent, "outside")
      write("project/test/a_test.rb")
      write("project/plugins/b_test.rb")
      write("outside/o_test.rb")
    end

    def teardown
      FileUtils.remove_entry(@parent)
    end

    def write(name)
      path = File.join(@parent, name)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "")
    end

    def refusal(*patterns)
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { Root.new(@root).files(patterns) }
      error.message
    end

    def test_an_alternative_in_braces_that_goes_above_the_root_gives_no_file_there
      assert_includes(refusal("{../outside,test}/*_test.rb"), "outside the project's root")
    end

    def test_an_absolute_pattern_outside_the_root_gives_no_file_there
      assert_includes(refusal(File.join(@outside, "*_test.rb")), "outside the project's root")
    end

    def test_a_symbolic_link_inside_the_root_to_a_file_outside_it_gives_no_file_there
      File.symlink(File.join(@outside, "o_test.rb"), File.join(@root, "test", "link_test.rb"))
      message = refusal("test/*_test.rb")

      assert_includes(message, %("test/link_test.rb"))
      assert_includes(message, File.realpath(File.join(@outside, "o_test.rb")))
    end

    def test_a_symbolic_link_inside_the_root_to_a_folder_outside_it_gives_no_file_there
      File.symlink(@outside, File.join(@root, "test", "linked"))

      assert_includes(refusal("test/linked/*_test.rb"), "o_test.rb")
    end

    def test_a_symbolic_link_to_a_folder_outside_the_root_is_no_file_to_load_either
      File.symlink(@outside, File.join(@root, "test", "linked"))

      assert_includes(refusal("test/*"), "linked")
    end

    def test_the_files_inside_the_root_come_whole_even_through_a_link_inside_it
      File.symlink(File.join(@root, "plugins"), File.join(@root, "test", "linked"))
      expected = %w[test/a_test.rb test/linked/b_test.rb].map { |name| File.join(File.expand_path(@root), name) }

      assert_equal(expected, Root.new(@root).files(["test/**/*_test.rb", "test/linked/*_test.rb"]))
    end

    def test_an_absolute_pattern_inside_the_root_gives_the_files_with_their_whole_paths
      root = File.realpath(@root)

      assert_equal([File.join(root, "test/a_test.rb")], Root.new(root).files([File.join(root, "test/*_test.rb")]))
    end

    def test_the_files_come_whole_from_a_root_that_is_itself_reached_through_a_symbolic_link
      through = File.join(@parent, "through")
      File.symlink(@root, through)

      assert_equal([File.join(through, "test/a_test.rb")], Root.new(through).files(["test/*_test.rb"]))
    end
  end
end
