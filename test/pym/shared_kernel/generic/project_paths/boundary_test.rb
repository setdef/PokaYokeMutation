# frozen_string_literal: true

require_relative("../../../../test_helper")
require "minitest/mock"
require "pym/shared_kernel/generic/project_paths/boundary"
require "tmpdir"

module PokaYokeMutation
  # Checks what SharedKernel::Generic::ProjectPaths::Boundary reads of a pattern's text, which needs no folder,
  # and, apart from the tests of Orchestrator::Scope::Files and of the test runners' Root, that
  # it leaves a root's own files alone.
  #
  # This class runs serially because its tests replace `File.realpath`, which every thread shares.
  class BoundaryTest < Minitest::Test
    Boundary = SharedKernel::Generic::ProjectPaths::Boundary
    private_constant(:Boundary)

    def outside?(pattern, root = "/work/shop")
      Boundary.new(root).outside_pattern?(pattern)
    end

    def test_a_pattern_inside_the_root_is_not_outside
      refute(outside?("lib/**/*.rb"))
    end

    def test_the_root_itself_is_not_outside
      refute(outside?("."))
    end

    def test_a_pattern_above_the_root_is_outside
      assert(outside?("../shop2/*.rb"))
    end

    def test_each_alternative_in_braces_is_read_as_a_pattern
      assert_equal(
        [true] * 3,
        ["{lib,../x}/*.rb", "{../x,lib}/*.rb", "lib/{a,../../b}.rb"].map do |glob|
          outside?(glob)
        end
      )
    end

    def test_alternatives_in_braces_inside_braces_are_read
      assert(outside?("{lib,{app,{test,../x}}}/*.rb"))
    end

    def test_two_groups_of_alternatives_make_every_combination
      assert(outside?("{lib,app}/{a,..}/../../*.rb"))
    end

    def test_an_empty_alternative_stands_for_nothing
      refute(outside?("lib{,/a}/*.rb"))
    end

    def test_an_empty_group_stands_for_nothing_so_its_neighbors_are_read_together
      assert(outside?("../{}outside/*.rb"))
      refute(outside?("lib/{}*.rb"))
    end

    def test_alternatives_that_stay_inside_the_root_are_inside
      refute(outside?("{lib,app/..,{test}}/*.rb"))
    end

    # A backslash is a path separator to Windows, so the name keeps no text that
    # the backslash could turn into `..`.
    def test_an_escaped_comma_is_no_part_of_a_group
      refute(outside?("{lib\\,../x}"))
    end

    def test_a_brace_with_no_other_brace_to_close_it_is_a_character_of_a_name
      assert_equal([false] * 2, ["{lib/../x", "lib}/../x"].map { |glob| outside?(glob) })
    end

    def test_a_pattern_of_bytes_that_are_not_utf8_is_read_inside_a_root_with_a_letter_outside_ascii
      globs = ["{lib,../caf\xE9}/*.rb", "{lib,caf\xE9}/*.rb"]

      assert_equal([true, false], globs.map { |glob| outside?(glob.b, "/rööt") })
    end

    # Windows gives a link's target as it was written, so the real path of a file
    # in the root can differ from the root's in the case of a letter.
    def test_where_paths_are_not_case_sensitive_a_file_whose_real_path_differs_in_case_is_inside
      root = File.expand_path("/Work/Shop")
      real = -> (path, *) { (path == root) ? path : path.sub(root, root.downcase) }
      boundary = -> (case_sensitive) { Boundary.new(root, case_sensitive:) }

      File.stub(:realpath, real) do
        assert_equal(["lib/a.rb"], boundary.call(false).keep_inside(["lib/a.rb"]))
        assert_raises(SharedKernel::Generic::UnsupportedError) { boundary.call(true).keep_inside(["lib/a.rb"]) }
      end
    end

    def test_where_paths_are_not_case_sensitive_a_pattern_that_differs_in_case_from_the_root_is_inside
      boundary = Boundary.new("/Work/Shop", case_sensitive: false)

      refute(boundary.outside_pattern?("/work/shop/lib/*.rb"))
    end

    def test_where_paths_are_case_sensitive_a_pattern_that_differs_in_case_from_the_root_is_outside
      assert(Boundary.new("/Work/Shop", case_sensitive: true).outside_pattern?("/work/shop/lib/*.rb"))
    end

    def test_no_file_is_nothing_to_refuse
      Dir.mktmpdir { |root| assert_empty(Boundary.new(root).keep_inside([])) }
    end
  end
end
