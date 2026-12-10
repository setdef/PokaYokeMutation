# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/verification/location"

module PokaYokeMutation
  # Checks that a location holds a start and an end position, and compares by
  # value.
  class LocationTest < Minitest::Test
    Location = SharedKernel::Verification::Location
    private_constant(:Location)

    parallelize_me!

    def start
      SharedKernel::Verification::Position.new(line: 3, column: 11)
    end

    def finish
      SharedKernel::Verification::Position.new(line: 3, column: 12)
    end

    def test_holds_its_start_and_end
      location = Location.new(start:, end: finish)

      assert_equal([start, finish], [location.start, location.end])
    end

    def test_locations_with_equal_positions_are_equal
      assert_equal(Location.new(start:, end: finish), Location.new(start, finish))
    end

    def test_a_round_trip_through_json_gives_an_equal_location
      location = Location.new(start:, end: finish)

      assert_equal(location, Location.from_json(location.to_json))
    end

    def test_a_location_without_an_end_is_refused
      assert_raises(ArgumentError) { Location.from_h({ start: start.as_json }.transform_keys(&:to_s)) }
    end

    def test_an_empty_location_starts_where_it_ends
      location = Location.new(start:, end: start)

      assert_equal(location.start, location.end)
    end

    def place(line, column)
      SharedKernel::Verification::Position.new(line:, column:)
    end

    def location(*numbers)
      start_line, start_column, end_line, end_column = numbers
      Location.new(place(start_line, start_column), place(end_line, end_column))
    end

    def test_a_location_contains_one_that_starts_no_sooner_and_ends_no_later
      outer = location(2, 5, 4, 1)
      inner = [location(2, 5, 4, 1), location(3, 1, 3, 9), location(2, 4, 3, 1), location(3, 1, 4, 2)]

      assert_equal([true, true, false, false], inner.map { |other| outer.contains?(other) })
    end
  end
end
