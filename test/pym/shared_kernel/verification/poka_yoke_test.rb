# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks that a poka-yoke holds its ID, name, file, and location, compares by
  # value, and survives a round trip through JSON.
  class PokaYokeTest < Minitest::Test
    PokaYoke = SharedKernel::Verification::PokaYoke
    private_constant(:PokaYoke)

    parallelize_me!

    include SampleValues

    def test_holds_its_members
      assert_equal(
        { id: "Shop::DiscountTest#test_rate", name: "test_rate", file: "test/shop/discount_test.rb", location: },
        sample_poka_yoke.to_h
      )
    end

    def test_poka_yokes_with_equal_members_are_equal
      assert_equal(sample_poka_yoke, PokaYoke.new(*sample_poka_yoke.to_h.values))
    end

    def test_poka_yokes_with_different_ids_differ
      refute_equal(sample_poka_yoke, PokaYoke.new(**sample_poka_yoke.to_h, id: "Shop::DiscountTest#test_bulk"))
    end

    def test_a_round_trip_through_json_gives_an_equal_poka_yoke
      assert_equal(sample_poka_yoke, PokaYoke.from_json(sample_poka_yoke.to_json))
    end

    def test_a_poka_yoke_with_no_file_or_location_survives_a_round_trip
      poka_yoke = PokaYoke.new(id: "Shop::DiscountTest#test_rate", name: "test_rate", file: nil, location: nil)

      assert_equal(poka_yoke, PokaYoke.from_json(poka_yoke.to_json))
    end

    def test_a_missing_location_is_refused
      object = { id: "a", name: "a", file: nil }.transform_keys(&:to_s)

      assert_raises(ArgumentError) { PokaYoke.from_h(object) }
    end
  end
end
