# frozen_string_literal: true

require_relative("../../../support/scope_files_project")
require_relative("../../../test_helper")

# Checks that a `scope` pattern that starts with `!` reads the case of
# letters as `Dir.glob` does on the system the tests run on: `Dir.glob` finds
# `lib/shop.rb` with `LIB/*.rb` on Windows, and on a macOS volume that ignores
# case, and finds nothing for it on Linux.
class ScopeFilesCaseTest < Minitest::Test
  parallelize_me!

  include ScopeFilesProject

  def setup
    super
    write("lib/shop.rb")
  end

  def left_out_by(pattern)
    selected("lib/*.rb") - Dir.glob(pattern, base: @root)
  end

  def test_a_pattern_that_leaves_out_by_a_folder_in_another_case_leaves_out_what_dir_glob_finds_there
    assert_equal(left_out_by("LIB/*.rb"), selected("lib/*.rb", "!LIB/*.rb"))
  end

  def test_a_pattern_that_leaves_out_by_a_file_in_another_case_leaves_out_what_dir_glob_finds_there
    assert_equal(left_out_by("lib/SHOP.RB"), selected("lib/*.rb", "!lib/SHOP.RB"))
  end

  def test_a_pattern_that_leaves_out_by_the_case_of_the_files_name_leaves_out_the_file
    assert_empty(selected("lib/*.rb", "!lib/shop.rb"))
  end
end
