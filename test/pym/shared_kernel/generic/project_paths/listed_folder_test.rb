# frozen_string_literal: true

require_relative("../../../../support/short_folder_name")
require_relative("../../../../test_helper")
require "fileutils"
require "pym/shared_kernel/generic/project_paths/listed_folder"
require "tmpdir"

module PokaYokeMutation
  # Checks the name that a folder is listed by, which on Windows can be its long
  # name where the folder was reached by its 8.3 short name.
  class ListedFolderTest < Minitest::Test
    ListedFolder = SharedKernel::Generic::ProjectPaths::ListedFolder
    private_constant(:ListedFolder)

    parallelize_me!

    def setup
      @parent = Dir.mktmpdir("pym-listed-folder-")
    end

    def teardown
      FileUtils.remove_entry(@parent)
    end

    def test_a_folder_reached_by_its_short_name_is_given_by_the_name_that_a_glob_lists
      folder = made("a folder with a long name")

      assert_equal(folder, ListedFolder.of(ShortFolderName.of(folder)))
    end

    def test_a_name_with_brackets_is_a_name_and_matches_only_its_folder
      folder = made("[ab]c")
      made("ac")

      assert_equal(folder, ListedFolder.of(folder))
    end

    def test_a_name_with_braces_is_a_name_and_matches_only_its_folder
      folder = made("{x,y}")
      made("x")

      assert_equal(folder, ListedFolder.of(folder))
    end

    def test_a_name_with_a_letter_outside_ascii_is_given_whole
      folder = made("caf\u00E9 folder")

      assert_equal(folder, ListedFolder.of(folder))
    end

    def test_a_folder_that_is_gone_is_given_as_it_was_named
      gone = File.join(@parent, "gone")

      assert_equal(gone, ListedFolder.of(gone))
    end

    def test_a_name_that_is_not_valid_utf8_is_given_as_it_was_named_with_its_tag
      name = File.join(@parent, "caf\xE9")

      assert_equal([name, name.encoding], [ListedFolder.of(name), ListedFolder.of(name).encoding])
    end

    def test_every_character_of_a_pattern_is_escaped_so_that_the_glob_reads_a_name
      patterns = []
      ListedFolder.of("a*b?c[d]e{f}g\\h", glob: -> (pattern) { patterns << pattern })

      assert_equal(["a\\*b\\?c\\[d\\]e\\{f\\}g\\\\h"], patterns)
    end

    def test_a_glob_that_lists_another_spelling_gives_that_spelling
      long = ["C:/Users/runneradmin/Temp"]

      assert_equal(long.first, ListedFolder.of("C:/Users/RUNNER~1/Temp", glob: -> (_) { long }))
    end

    def test_without_an_argument_it_gives_the_working_folder
      assert_equal(ListedFolder.of(Dir.pwd), ListedFolder.of)
    end

    private def made(name)
      File.join(@parent, name).tap { |folder| FileUtils.mkdir_p(folder) }
    end
  end
end
