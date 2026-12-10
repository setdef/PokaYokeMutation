# frozen_string_literal: true

require_relative("../../../../../test_helper")
require "pym/shared_kernel/generic/project_paths/boundary/path_containment"

module PokaYokeMutation
  # Checks which paths a folder holds, with paths that are case sensitive and
  # with paths that are not.
  class PathContainmentTest < Minitest::Test
    parallelize_me!

    def inside?(path, root = "/work/shop", case_sensitive: true)
      SharedKernel::Generic::ProjectPaths::Boundary::PathContainment.new(case_sensitive).inside?(path, root)
    end

    def test_a_file_in_the_folder_is_inside
      assert(inside?("/work/shop/lib/a.rb"))
    end

    def test_the_folder_itself_is_inside
      assert(inside?("/work/shop"))
    end

    def test_a_folder_whose_name_begins_with_the_name_of_the_folder_is_outside
      refute(inside?("/work/shop2/a.rb"))
    end

    def test_where_paths_are_case_sensitive_a_path_that_differs_in_case_is_outside
      refute(inside?("/Work/Shop/a.rb"))
    end

    def test_where_paths_are_not_case_sensitive_a_path_that_differs_in_case_is_inside
      assert(inside?("/Work/Shop/a.rb", case_sensitive: false))
    end
  end
end
