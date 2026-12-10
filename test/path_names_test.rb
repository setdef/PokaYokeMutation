# frozen_string_literal: true

require_relative("support/path_names")
require_relative("test_helper")
require "fileutils"
require "tmpdir"

# Whether a folder holds a name, for files laid out in a folder of their own
# on every system.
class PathNamesTest < Minitest::Test
  parallelize_me!

  def setup
    super
    @folder = File.realpath(Dir.mktmpdir("pym-path-names-test-"))
    FileUtils.mkdir_p(File.join(@folder, "kept"))
    File.write(File.join(@folder, "file.rb"), "")
  end

  def teardown
    FileUtils.remove_entry(@folder)
  end

  def test_a_folder_holds_the_name_of_a_file_in_it
    assert(PathNames.new.named?(File.join(@folder, "file.rb")))
  end

  def test_a_folder_holds_the_name_of_a_folder_in_it
    assert(PathNames.new.named?(File.join(@folder, "kept")))
  end

  def test_a_folder_does_not_hold_a_name_that_is_not_in_it
    refute(PathNames.new.named?(File.join(@folder, "absent.rb")))
  end

  def test_a_folder_that_does_not_exist_holds_no_name
    refute(PathNames.new.named?(File.join(@folder, "absent", "file.rb")))
  end
end
