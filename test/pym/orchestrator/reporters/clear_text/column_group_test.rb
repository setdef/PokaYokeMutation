# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/orchestrator/reporters/clear_text/column_group"
require "pym/orchestrator/reporters/clear_text/table_column"
require "pym/orchestrator/reporters/ink"

module PokaYokeMutation
  # Checks that a group's heading spans its columns and the bars between
  # them, whichever of the two is wider.
  class ColumnGroupTest < Minitest::Test
    Reporters = Orchestrator::Reporters
    private_constant(:Reporters)

    parallelize_me!

    def group(title)
      columns = %w[a b].map { |header| Reporters::ClearText::TableColumn.new(header, []) { "" } }
      Reporters::ClearText::ColumnGroup.new(title, Reporters::Ink.new(enabled: false), *columns)
    end

    def widths(group)
      [group.line.length, group.lines.length]
    end

    def test_refuses_a_group_with_no_column
      error = assert_raises(ArgumentError) { Reporters::ClearText::ColumnGroup.new("scores", Reporters::Ink.new(enabled: false)) }

      assert_equal("a group needs a column", error.message)
    end

    def test_widens_a_short_heading_to_span_the_columns_and_the_bar_between_them
      assert_equal([7, 7], widths(group("ab")))
    end

    def test_widens_the_first_column_under_a_heading_wider_than_the_columns
      assert_equal([16, 16], widths(group("a long heading")))
    end
  end
end
