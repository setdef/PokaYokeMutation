# frozen_string_literal: true

require_relative("test_helper")
require "tmpdir"

# Whether the suite's Dir.tmpdir gives the temporary folder under the name that
# Dir.glob lists it by, whatever characters the folder's path holds. A stand-in
# for the listing gives another spelling than the path's, as Windows does for an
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

  def test_the_folder_is_given_under_the_name_that_the_listing_gives
    folder = ListedTemporaryFolder.new("C:/Users/RUNNER~1/Temp", listing: -> (_) { "C:/Users/runneradmin/Temp" })

    assert_equal("C:/Users/runneradmin/Temp", temporary_folders(folder).tmpdir)
  end

  def test_the_listing_is_asked_about_the_folder_it_was_given
    asked = []
    ListedTemporaryFolder.new("raw", listing: -> (folder) { asked.push(folder).then { "listed" } })

    assert_equal(["raw"], asked)
  end

  def test_the_suites_folder_is_named_as_pyms_listed_folder_names_it
    suites = Dir.singleton_class.ancestors.grep(ListedTemporaryFolder).first
    long = ["C:/Users/runneradmin/Temp"]

    assert_equal(long.first, suites.listing.call("C:/Users/RUNNER~1/Temp", glob: -> (_) { long }))
  end

  def test_each_call_gives_a_string_that_the_caller_may_change
    target = temporary_folders(ListedTemporaryFolder.new("raw", listing: -> (_) { "listed" }))

    first = target.tmpdir
    first << "!"

    assert_equal(["listed!", "listed", false], [first, target.tmpdir, target.tmpdir.frozen?])
  end
end
