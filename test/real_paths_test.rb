# frozen_string_literal: true

require_relative("support/real_paths")
require_relative("test_helper")
require "fileutils"
require "tmpdir"

# The real path of a path, for files laid out in a folder of their own on every
# system.
class RealPathsTest < Minitest::Test
  parallelize_me!

  def setup
    super
    @folder = File.realpath(Dir.mktmpdir("pym-real-paths-test-"))
    @file = File.join(@folder, "kept", "file.rb")
    FileUtils.mkdir_p(File.dirname(@file))
    File.write(@file, "")
  end

  def teardown
    FileUtils.remove_entry(@folder)
  end

  def test_a_file_in_a_folder_is_its_own_real_path
    assert_equal(@file, RealPaths.new.real(@file))
  end

  def test_a_symbolic_link_to_a_file_has_the_real_path_of_the_file
    link = File.join(@folder, "link.rb")
    File.symlink(@file, link)

    assert_equal(@file, RealPaths.new.real(link))
  end

  def test_a_file_in_a_symbolic_link_to_a_folder_has_the_real_path_of_the_file_in_the_folder
    File.symlink(File.dirname(@file), File.join(@folder, "links"))

    assert_equal(@file, RealPaths.new.real(File.join(@folder, "links", "file.rb")))
  end

  def test_a_path_in_a_folder_that_does_not_exist_has_no_real_path
    assert_raises(Errno::ENOENT) { RealPaths.new.real(File.join(@folder, "absent", "file.rb")) }
  end
end
