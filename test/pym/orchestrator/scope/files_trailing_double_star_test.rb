# frozen_string_literal: true

require_relative("../../../support/scope_files_project")
require_relative("../../../test_helper")

# Checks that a `scope` pattern that ends in `**` matches every file below its
# folder, at any depth, as StrykerJS does, and that a `**` anywhere else in a
# pattern reads as `Dir.glob` reads it.
class ScopeFilesTrailingDoubleStarTest < Minitest::Test
  parallelize_me!

  include ScopeFilesProject

  FILES = %w[
    lib/shop.rb
    lib/generated/schema.rb
    lib/generated/models/order.rb
    lib/generated/models/deep/line.rb
    lib/generated/.hidden.rb
    lib/generated/.cache/entry.rb
    app/generated/schema.rb
    README.md
  ].freeze
  # Every file below lib/generated/ that no dot hides.
  GENERATED = %w[lib/generated/models/deep/line.rb lib/generated/models/order.rb lib/generated/schema.rb].freeze
  private_constant(:FILES, :GENERATED)

  def setup
    super
    FILES.each { |name| write(name) }
  end

  def test_a_pattern_that_ends_in_two_stars_matches_every_file_below_the_folder_at_any_depth_and_none_with_a_dot_name
    assert_equal(GENERATED, selected("lib/generated/**"))
  end

  def test_a_pattern_that_starts_with_an_exclamation_mark_and_ends_in_two_stars_leaves_out_every_file_below_the_folder
    assert_equal(%w[lib/shop.rb], selected("lib/**/*.rb", "!lib/generated/**"))
  end

  def test_a_pattern_of_two_stars_alone_matches_every_file_at_any_depth
    assert_equal(["README.md", "app/generated/schema.rb", *GENERATED, "lib/shop.rb"], selected("**"))
  end

  def test_a_pattern_of_two_stars_alone_with_an_exclamation_mark_leaves_out_every_file
    assert_empty(selected("**/*.rb", "!**"))
  end

  def test_a_group_of_alternatives_that_ends_in_two_stars_matches_every_file_below_each_folder
    assert_equal(["app/generated/schema.rb", *GENERATED], selected("{lib,app}/generated/**"))
  end

  def test_an_alternative_that_ends_in_two_stars_next_to_one_that_does_not_reads_each_as_its_own_pattern
    assert_equal([*GENERATED, "lib/shop.rb"], selected("lib/{generated/**,shop.rb}"))
  end

  def test_two_stars_in_the_middle_of_a_pattern_match_any_number_of_folders_as_before
    assert_equal(%w[lib/generated/models/deep/line.rb], selected("lib/**/deep/*.rb"))
  end

  def test_a_name_after_two_stars_in_the_middle_of_a_pattern_matches_only_files_of_that_name
    assert_equal(%w[lib/generated/schema.rb], selected("lib/**/schema.rb"))
  end

  def test_three_stars_at_the_end_of_a_pattern_read_as_before
    assert_equal(%w[lib/shop.rb], selected("lib/***"))
  end

  def test_the_files_a_later_pattern_matches_are_all_selected_after_a_leaving_out_pattern_that_comes_first
    assert_equal(GENERATED, selected("!lib/generated/**", "lib/generated/**"))
  end

  def test_a_file_left_out_by_a_pattern_that_ends_in_two_stars_is_selected_again_when_a_later_pattern_matches_it
    assert_equal(
      %w[lib/generated/schema.rb lib/shop.rb],
      selected("lib/**/*.rb", "!lib/generated/**", "lib/generated/schema.rb")
    )
  end
end
