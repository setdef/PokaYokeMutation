# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/clear_text/file_tree"
require "pym/orchestrator/reporters/clear_text/miss_rate_columns"
require "pym/orchestrator/reporters/clear_text/miss_rate_table"
require "pym/orchestrator/reporters/clear_text/zone_style"
require "pym/orchestrator/reporters/ink"

module PokaYokeMutation
  # The expected table is the one that StrykerJS draws for the same counts,
  # with miss rates in place of scores.
  class MissRateTableTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    private_constant(:Reporters)

    parallelize_me!

    DISCOUNT = <<~TABLE.chomp
      -------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                   |        % Miss rate |            |           |                    |               |                |                |
      File         | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
      -------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
      All files    | 66.67 |      50.00 |          1 |         0 |                  1 |             1 |              0 |              0 |
       discount.rb | 66.67 |      50.00 |          1 |         0 |                  1 |             1 |              0 |              0 |
      -------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
    TABLE
    NESTED = <<~TABLE.chomp
      ---------------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                           |        % Miss rate |            |           |                    |               |                |                |
      File                 | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
      ---------------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
      All files            |  0.00 |       0.00 |          1 |         1 |                  0 |             0 |              0 |              0 |
       models              |  0.00 |       0.00 |          1 |         0 |                  0 |             0 |              0 |              0 |
        order_line_item.rb |  0.00 |       0.00 |          1 |         0 |                  0 |             0 |              0 |              0 |
       user.rb             |  0.00 |       0.00 |          0 |         1 |                  0 |             0 |              0 |              0 |
      ---------------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
    TABLE
    Entry = Struct.new(:path, :statuses)
    private_constant(:DISCOUNT, :NESTED, :Entry)

    def table(*files, color: false, yellow: 20, red: 40)
      rows = Reporters::ClearText::FileTree.new(files.map { |path, statuses| Entry.new(path, statuses) }).rows
      zones = Reporters::ClearText::ZoneStyle.new(yellow:, red:)
      columns = Reporters::ClearText::MissRateColumns.new(rows, zones:, ink: Reporters::Ink.new(enabled: color))
      Reporters::ClearText::MissRateTable.new(rows, columns).to_s
    end

    def first_row(*files, **)
      table(*files, **).lines[4]
    end

    def rated(rejected, falsely_accepted)
      ["a.rb", (["Rejected"] * rejected) + (["FalselyAccepted"] * falsely_accepted)]
    end

    def test_draws_the_miss_rates_and_the_counts_of_each_file_and_of_all_files
      assert_equal(DISCOUNT, table(["lib/discount.rb", %w[Rejected FalselyAccepted NoControls]]))
    end

    def test_indents_each_row_by_its_depth_and_widens_the_first_column_to_the_longest_name
      assert_equal(NESTED, table(["app/models/order_line_item.rb", %w[Rejected]], ["app/user.rb", %w[Timeout]]))
    end

    def test_counts_compile_errors_and_runtime_errors_in_a_column_each
      errors = first_row(["a.rb", %w[RuntimeError CompileError CompileError Ignored]])

      assert_includes(errors, "|                  0 |             0 |              2 |              1 |")
    end

    def test_writes_n_a_where_a_row_has_no_red_rabbit_that_could_be_missed
      assert_includes(first_row(["a.rb", %w[Ignored]]), "|   n/a |        n/a |")
    end

    def test_colors_a_miss_rate_at_the_start_of_the_yellow_zone_green_and_the_whole_cell
      assert_includes(first_row(rated(4, 1), color: true), "|\e[32m 20.00 \e[39m|\e[32m      20.00 \e[39m|")
    end

    def test_colors_a_miss_rate_at_the_start_of_the_red_zone_yellow
      assert_includes(first_row(rated(3, 2), color: true), "|\e[33m 40.00 \e[39m|\e[33m      40.00 \e[39m|")
    end

    def test_colors_a_miss_rate_in_the_red_zone_red
      assert_includes(first_row(rated(1, 2), color: true), "|\e[31m 66.67 \e[39m|\e[31m      66.67 \e[39m|")
    end

    def test_colors_both_miss_rates_equal_to_a_zone_limit_that_floating_point_misplaces_as_at_it
      row = first_row(rated(18, 7), color: true, yellow: 28)

      assert_includes(row, "|\e[32m 28.00 \e[39m|\e[32m      28.00 \e[39m|")
    end

    def test_colors_the_controlled_miss_rate_of_a_file_with_no_controls_as_all_missed
      row = first_row(["a.rb", %w[NoControls NoControls]], color: true, red: 100)

      assert_includes(row, "|\e[33m 100.00 \e[39m|\e[33m     100.00 \e[39m|")
    end

    def test_colors_n_a_grey
      assert_includes(first_row(["a.rb", %w[Ignored]], color: true), "|\e[90m   n/a \e[39m|\e[90m        n/a \e[39m|")
    end

    def test_measures_a_file_name_in_utf_16_code_units_as_stryker_js_does
      lines = table(["lib/\u{1F600}\u{1F600}\u{1F600}\u{1F600}.rb", %w[Rejected]]).lines

      names = [lines[4], lines[5]].map { |line| line[/\A.*?\|/] }

      assert_equal(["All files    |", " \u{1F600}\u{1F600}\u{1F600}\u{1F600}.rb |"], names)
    end

    def test_draws_only_the_root_row_for_a_run_with_no_files
      assert_equal(
        "All files |   n/a |        n/a |          0 |         0 |                  0 |             0 |              " \
          "0 |              0 |\n",
        first_row
      )
    end
  end
end
