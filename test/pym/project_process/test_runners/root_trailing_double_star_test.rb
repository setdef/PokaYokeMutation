# frozen_string_literal: true

require_relative("../../../support/scope_files_project")
require_relative("../../../test_helper")
require "pym/project_process/test_runners/root"

module PokaYokeMutation
  # Checks that a `minitest.testFiles` or `rspec.testFiles` pattern that ends
  # in `**` matches every file below its folder, at any depth, and no folder,
  # as StrykerJS does, and that a `**` anywhere else in a pattern reads as
  # `Dir.glob` reads it.
  class RootTrailingDoubleStarTest < Minitest::Test
    parallelize_me!

    include ScopeFilesProject

    FILES = %w[
      test/helper.rb
      test/models/order_test.rb
      test/models/deep/line_test.rb
      test/models/.hidden_test.rb
      test/.cache/entry_test.rb
      spec/order_spec.rb
    ].freeze
    private_constant(:FILES)

    def setup
      super
      FILES.each { |name| write(name) }
    end

    def test_a_pattern_that_ends_in_two_stars_gives_every_file_below_the_folder_at_any_depth_and_no_folder
      assert_equal(%w[test/helper.rb test/models/deep/line_test.rb test/models/order_test.rb], found("test/**"))
    end

    def test_a_pattern_of_two_stars_alone_gives_every_file_at_any_depth
      assert_equal(
        %w[spec/order_spec.rb test/helper.rb test/models/deep/line_test.rb test/models/order_test.rb],
        found("**")
      )
    end

    def test_a_group_of_alternatives_that_ends_in_two_stars_gives_every_file_below_each_folder
      assert_equal(
        %w[spec/order_spec.rb test/models/deep/line_test.rb test/models/order_test.rb],
        found("{spec,test/models}/**")
      )
    end

    def test_an_alternative_that_ends_in_two_stars_next_to_one_that_does_not_reads_each_as_its_own_pattern
      assert_equal(%w[spec/order_spec.rb test/helper.rb], found("{spec/**,test/*.rb}"))
    end

    def test_two_stars_in_the_middle_of_a_pattern_match_any_number_of_folders_as_before
      assert_equal(%w[test/models/deep/line_test.rb test/models/order_test.rb], found("test/**/*_test.rb"))
    end

    def test_a_pattern_that_names_a_folder_gives_the_folder_as_before
      assert_equal(%w[test], found("test"))
    end

    def test_a_pattern_that_ends_in_one_star_gives_the_folders_in_it_as_before
      assert_equal(%w[test/helper.rb test/models], found("test/*"))
    end

    def test_a_file_that_two_patterns_give_is_given_once
      assert_equal(
        %w[test/helper.rb test/models/deep/line_test.rb test/models/order_test.rb],
        found("test/**", "test/*.rb")
      )
    end

    def found(*patterns)
      root = ProjectProcess::TestRunners::Root.new(@root)
      root.files(patterns).map { |path| root.relative(path) }
    end
  end
end
