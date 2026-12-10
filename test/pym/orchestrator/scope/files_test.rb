# frozen_string_literal: true

require_relative("../../../support/scope_files_project")
require_relative("../../../test_helper")

# Checks which files of a project's root `pym` selects with the `scope` patterns.
class ScopeFilesTest < Minitest::Test
  parallelize_me!

  include ScopeFilesProject

  FILES = %w[
    lib/shop.rb
    lib/shop/cart.rb
    lib/shop/cart_test.rb
    lib/generated/schema.rb
    app/models/order.rb
    app/views/order.html.erb
    test/shop_test.rb
  ].freeze
  private_constant(:FILES)

  def setup
    super
    FILES.each { |name| write(name) }
  end

  def test_the_files_that_a_pattern_matches_are_selected_as_paths_from_the_root_in_order
    found = selected("lib/**/*.rb")

    assert_equal(%w[lib/generated/schema.rb lib/shop.rb lib/shop/cart.rb lib/shop/cart_test.rb], found)
  end

  def test_a_pattern_that_starts_with_an_exclamation_mark_leaves_out_what_the_patterns_before_it_matched
    assert_equal(%w[lib/shop.rb lib/shop/cart.rb], selected("lib/**/*.rb", "!**/*_test.rb", "!lib/generated/**/*"))
  end

  def test_a_file_left_out_is_selected_again_when_a_later_pattern_matches_it
    assert_equal(%w[lib/shop.rb lib/shop/cart_test.rb], selected("lib/*.rb", "!**/*_test.rb", "lib/**/*_test.rb"))
  end

  def test_a_file_that_two_patterns_match_is_selected_once
    assert_equal(%w[app/models/order.rb lib/shop.rb], selected("lib/*.rb", "{app,lib}/{models/,}*.rb"))
  end

  def test_a_folder_whose_name_matches_is_no_file
    FileUtils.mkdir_p(File.join(@root, "lib/folder.rb"))

    assert_equal(%w[lib/shop.rb], selected("lib/*.rb"))
  end

  def test_a_pattern_that_goes_up_and_comes_back_gives_the_path_from_the_root
    assert_equal(%w[app/models/order.rb], selected("lib/../app/**/*.rb"))
  end

  def test_an_absolute_pattern_inside_the_root_gives_the_path_from_the_root
    poka_yokes = File.join(@root, "**/*_test.rb")

    assert_equal(%w[lib/shop/cart.rb], selected(File.join(@root, "lib/shop/*.rb"), "!#{poka_yokes}"))
  end

  def test_without_a_pattern_the_selection_is_empty
    assert_empty(selected)
  end
end
