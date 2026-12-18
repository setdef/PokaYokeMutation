# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")

module PokaYokeMutation
  # Checks that a red rabbit test holds its red rabbit, kind, poka-yokes,
  # controls, and time limit, compares by value, and comes back equal from a
  # round trip through JSON.
  class RedRabbitTestTest < Minitest::Test
    RedRabbitTest = SharedKernel::Verification::RedRabbitTest
    private_constant(:RedRabbitTest)

    parallelize_me!

    include SampleValues

    def test_holds_its_members
      assert_equal(
        {
          red_rabbit:,
          static: false,
          poka_yoke_ids: ["Shop::DiscountTest#test_rate"],
          controls: ["Shop::DiscountTest#test_rate"],
          timeout_ms: 1500,
        },
        red_rabbit_test.to_h.except(:hit_limit)
      )
    end

    def test_has_no_hit_limit_by_default
      assert_nil(red_rabbit_test.hit_limit)
    end

    def test_runs_with_equal_members_are_equal
      assert_equal(red_rabbit_test, RedRabbitTest.new(*red_rabbit_test.to_h.values))
    end

    def test_runs_with_different_time_limits_differ
      refute_equal(red_rabbit_test, RedRabbitTest.new(**red_rabbit_test.to_h, timeout_ms: 2000))
    end

    def test_a_round_trip_through_json_gives_an_equal_run
      assert_equal(red_rabbit_test, RedRabbitTest.from_json(red_rabbit_test.to_json))
    end

    def test_a_static_run_survives_a_round_trip
      run = RedRabbitTest.new(**red_rabbit_test.to_h, static: true)

      assert_equal(run, RedRabbitTest.from_json(run.to_json))
    end

    def test_a_static_run_can_have_fewer_controls_than_poka_yokes_it_runs
      poka_yokes = { static: true, poka_yoke_ids: %w[A#test_a B#test_b], controls: %w[B#test_b] }
      run = RedRabbitTest.new(**red_rabbit_test.to_h, **poka_yokes)

      assert_equal(run, RedRabbitTest.from_json(run.to_json))
    end

    def test_a_runs_process_has_its_red_rabbit_active
      assert_equal(7, red_rabbit_test.red_rabbit_id)
    end

    def test_a_run_is_known_to_the_fork_parent_by_its_red_rabbits_id
      assert_equal({ red_rabbit: 7 }.transform_keys(&:to_s), red_rabbit_test.relay_key)
    end

    def test_a_missing_red_rabbit_is_refused
      object = { static: false, poka_yoke_ids: [], controls: [], timeout_ms: 1500 }.transform_keys(&:to_s)

      assert_raises(ArgumentError) { RedRabbitTest.from_h(object) }
    end
  end
end
