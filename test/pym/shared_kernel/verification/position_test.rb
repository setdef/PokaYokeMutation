# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/verification/position"

module PokaYokeMutation
  # Checks that a position holds a line and a column, and compares by value.
  class PositionTest < Minitest::Test
    Position = SharedKernel::Verification::Position
    private_constant(:Position)

    parallelize_me!

    def test_holds_its_line_and_column
      position = Position.new(line: 3, column: 11)

      assert_equal([3, 11], [position.line, position.column])
    end

    def test_positions_with_the_same_line_and_column_are_equal
      assert_equal(Position.new(line: 3, column: 11), Position.new(3, 11))
    end

    def test_a_round_trip_through_json_gives_an_equal_position
      position = Position.new(line: 3, column: 11)

      assert_equal(position, Position.from_json(position.to_json))
    end

    def test_positions_on_different_columns_differ
      refute_equal(Position.new(line: 3, column: 11), Position.new(line: 3, column: 12))
    end
  end
end
