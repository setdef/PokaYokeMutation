# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/scripted_isolation")
require_relative("../../../test_helper")
require "pym/orchestrator/verification/baselines"
require "pym/orchestrator/verification/slowdown"

module PokaYokeMutation
  # Checks how the pipeline measures the slowdown of the runs that timed out,
  # with a stand-in for the isolation adapter, so it runs on every system.
  class VerificationSlowdownTest < Minitest::Test
    Verification = Orchestrator::Verification
    private_constant(:Verification)

    parallelize_me!

    include SampleValues

    def green_rabbit_test
      results = [["a", 2000.0], ["b", 1000.0]].map do |id, duration_ms|
        sample_result(status: "passed", failure_message: nil).with(poka_yoke: sample_poka_yoke.with(id:), duration_ms:)
      end
      green_rabbit_test_result.with(results:)
    end

    def held(id, poka_yoke_ids)
      red_rabbit_test.with(red_rabbit: red_rabbit.with(id:), poka_yoke_ids:, timeout_ms: 8000)
    end

    def measured(statuses, runs, width: 4)
      isolation = ScriptedIsolation.new(statuses)
      factor = Verification::Slowdown.new(green_rabbit_test, width).measured(isolation, runs)
      [factor, isolation]
    end

    def test_each_baseline_runs_a_held_runs_poka_yokes_with_no_red_rabbit_active_beside_the_others
      _, isolation = measured(
        { -1 => ["FalselyAccepted 4000"], -2 => ["FalselyAccepted 2000"] },
        [held(5, ["a"]), held(6, ["b"])]
      )

      assert_equal([[[-1, -2]], [[32_000, 32_000]]], [isolation.calls, isolation.limits])
    end

    def test_no_more_baselines_run_than_the_width
      runs = [5, 6, 7].map { |id| held(id, ["a"]) }
      _, isolation = measured({ -1 => ["FalselyAccepted 4000"], -2 => ["FalselyAccepted 2000"] }, runs, width: 2)

      assert_equal([[-1, -2]], isolation.calls)
    end

    def test_the_slowdown_is_the_largest_of_the_baselines_against_their_poka_yokes_in_the_green_rabbit_test
      factor, = measured(
        { -1 => ["FalselyAccepted 3600"], -2 => ["FalselyAccepted 4500"] },
        [held(5, ["a"]), held(6, %w[a b])]
      )

      assert_in_delta(1.8, factor)
    end

    def test_the_slowdown_is_never_more_than_the_number_of_baselines_at_once
      factor, = measured(
        { -1 => ["FalselyAccepted 9000"], -2 => ["FalselyAccepted 1000"] },
        [held(5, ["a"]), held(6, ["b"])]
      )

      assert_in_delta(2.0, factor)
    end

    def test_a_rejected_baseline_measures_nothing
      factor, = measured({ -1 => ["Rejected 500"], -2 => ["FalselyAccepted 1500"] }, [held(5, ["a"]), held(6, ["b"])])

      assert_in_delta(1.5, factor)
    end

    def test_no_slowdown_is_measured_when_every_baseline_timed_out
      factor, = measured({ -1 => ["Timeout 32000"] }, [held(5, ["a"])])

      assert_nil(factor)
    end

    def test_a_baseline_faster_than_the_green_rabbit_test_measures_no_slowdown_below_one
      factor, = measured({ -1 => ["FalselyAccepted 1000"] }, [held(5, ["a"])])

      assert_in_delta(1.0, factor)
    end

    def test_a_baseline_whose_poka_yokes_took_no_time_in_the_green_rabbit_test_measures_nothing
      instant_result = sample_result(status: "passed", failure_message: nil).with(duration_ms: 0.0)
      instant = green_rabbit_test_result.with(results: [instant_result])
      isolation = ScriptedIsolation.new({ -1 => ["FalselyAccepted 1000"] })

      assert_nil(Verification::Slowdown.new(instant, 4).measured(isolation, [held(5, [sample_poka_yoke.id])]))
    end

    def test_a_result_of_a_run_that_is_no_baseline_names_the_run
      baseline = Verification::Baseline.new(run: held(-1, ["a"]), alone_ms: 2000.0)
      stranger = red_rabbit_result.with(red_rabbit: red_rabbit.with(id: 9))
      isolation = Object.new
      isolation.define_singleton_method(:run_all) { |_runs, &block| block.call(stranger) }
      error = assert_raises(ArgumentError) { Verification::Baselines.new([baseline]).measured(isolation) }

      assert_equal(
        "pym got the result of a run with the ID 9, which isn't one of the runs that it started " \
          "to measure how much runs at once slow each other.",
        error.message
      )
    end

    def test_a_scaled_run_has_its_limit_times_the_slowdown_rounded_up
      assert_equal(12_001, Verification::Slowdown.scaled(held(5, ["a"]), 1.500_1).timeout_ms)
    end
  end
end
