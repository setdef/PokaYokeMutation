# frozen_string_literal: true

require_relative("../../../../support/clear_text_output")

module PokaYokeMutation
  # The tree of tests lays out files as StrykerJS's clear-text reporter does.
  class ClearTextReportTestFilesTest < Minitest::Test
    parallelize_me!

    include ClearTextOutput

    NONE = "✘ it [line 2] (control of 0)"
    private_constant(:NONE)

    def tree_of(*files)
      poka_yokes = files.map do |file|
        location = SharedKernel::Verification::Location.new(
          start: SharedKernel::Verification::Position.new(line: 2, column: 3),
          end: SharedKernel::Verification::Position.new(line: 2, column: 30)
        )
        SharedKernel::Verification::PokaYoke.new(id: "#{file}#it", name: "it", file:, location:)
      end
      written { [green_rabbit_test_of(poka_yokes), *completed(Run.falsely_accepted)] }[/\A\n(.*?)\n\n/m, 1]
    end

    def test_shows_each_test_file_under_the_folders_that_only_some_share_in_order_of_the_names
      expected = <<~TREE.chomp
        All poka-yokes
          a/x_test.rb
            #{NONE}
          b/y_test.rb
            #{NONE}
          c_test.rb
            #{NONE}
      TREE

      assert_equal(expected, tree_of("test/b/y_test.rb", "test/a/x_test.rb", "test/c_test.rb"))
    end

    def test_joins_the_folders_that_hold_one_folder_and_stops_at_a_folder_that_holds_more
      expected = <<~TREE.chomp
        All poka-yokes
          a/b
            x_test.rb
              #{NONE}
            y_test.rb
              #{NONE}
          z_test.rb
            #{NONE}
      TREE

      assert_equal(expected, tree_of("test/a/b/x_test.rb", "test/a/b/y_test.rb", "test/z_test.rb"))
    end

    def test_lists_the_poka_yokes_that_have_no_file_directly_under_all_poka_yokes
      assert_equal("All poka-yokes\n  #{NONE}", tree_of(nil))
    end

    def test_lists_the_poka_yokes_that_have_no_file_before_the_files_that_some_have
      assert_equal("All poka-yokes\n  \n    #{NONE}\n  a_test.rb\n    #{NONE}", tree_of("a_test.rb", nil))
    end
  end
end
