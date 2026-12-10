# frozen_string_literal: true

require_relative("test_helper")
require "fileutils"
require "tmpdir"

# Whether the suite's Dir.tmpdir gives the temporary folder under the name that
# Dir.glob lists it by, whatever characters the folder's path holds. A stand-in
# for Dir.glob gives another spelling than the path's, as Windows does for an
# 8.3 short name, so that the tests see the difference on every system.
class ListedTemporaryFolderTest < Minitest::Test
  parallelize_me!

  # Something that has the module's +tmpdir+, as Dir does.
  def temporary_folders(folder)
    Object.new.extend(folder)
  end

  def test_the_suites_dir_has_the_module_in_front_of_its_own_tmpdir
    assert_includes(Dir.singleton_class.ancestors.map(&:class), ListedTemporaryFolder)
  end

  def test_the_folder_is_given_under_the_name_that_the_glob_lists
    folder = ListedTemporaryFolder.new("C:/Users/RUNNER~1/Temp", glob: -> (_) { ["C:/Users/runneradmin/Temp"] })

    assert_equal("C:/Users/runneradmin/Temp", temporary_folders(folder).tmpdir)
  end

  def test_every_character_of_a_pattern_is_escaped_so_that_the_glob_reads_a_name
    patterns = []
    ListedTemporaryFolder.new("a*b?c[d]e{f}g\\h", glob: -> (pattern) { patterns << pattern })

    assert_equal(["a\\*b\\?c\\[d\\]e\\{f\\}g\\\\h"], patterns)
  end

  def test_a_name_with_pattern_characters_is_given_whole_and_not_as_its_sibling
    Dir.mktmpdir("pym-listed-temporary-") do |parent|
      folder = File.join(parent, "[ab]{x,y}")
      FileUtils.mkdir_p([folder, File.join(parent, "ax")])

      assert_equal(folder, temporary_folders(ListedTemporaryFolder.new(folder)).tmpdir)
    end
  end

  def test_each_call_gives_a_string_that_the_caller_may_change
    target = temporary_folders(ListedTemporaryFolder.new("raw", glob: -> (_) { ["listed"] }))

    first = target.tmpdir
    first << "!"

    assert_equal(["listed!", "listed", false], [first, target.tmpdir, target.tmpdir.frozen?])
  end
end
