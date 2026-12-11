# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/tied_miss_rates")
require "pym/orchestrator/minimum_miss_rate"
require "pym/orchestrator/miss_rate"

module PokaYokeMutation
  # Checks the exit status of `pym verify` for a miss rate and `andon`: pym pulls the andon cord only for a miss
  # rate over it, and a miss rate equal to it passes whatever floating point makes of its percentage.
  class CLIExitAndonTest < Minitest::Test
    parallelize_me!

    include CLIProject

    def of(misses, total)
      RecordingPipeline.new(miss_rate: Orchestrator::MissRate.new(misses:, detected: total - misses))
    end

    def test_a_miss_rate_over_andon_exits_with_status_one
      outcome = pym("verify", "--andon", "20", pipeline: of(201, 1000))

      said = "Andon cord pulled: the miss rate, 20.10%, is over 20% (andon).\n"

      assert_equal([1, said], [outcome.status, outcome.err])
    end

    def test_a_miss_rate_at_andon_exits_with_status_zero
      outcome = pym("verify", "--andon", "20", pipeline: of(1, 5))

      assert_equal([0, ""], [outcome.status, outcome.err])
    end

    TiedMissRates.each_test(self, "a_miss_rate_at_andon_exits_with_status_zero") do |rate, ceiling|
      outcome = pym("verify", "--andon", ceiling.to_s, pipeline: RecordingPipeline.new(miss_rate: rate))

      assert_equal(0, outcome.status)
    end

    def test_a_miss_rate_over_a_decimal_andon_by_a_hair_exits_with_status_one
      outcome = pym("verify", "--andon", "33.33", pipeline: of(1, 3))

      assert_equal(
        [1, "Andon cord pulled: the miss rate, 33.33%, is over 33.33% (andon).\n"],
        [outcome.status, outcome.err]
      )
    end

    def test_a_miss_rate_with_no_andon_exits_with_status_zero
      assert_equal(0, pym("verify", pipeline: of(1, 1)).status)
    end

    def test_a_minimum_miss_rate_over_andon_exits_with_status_one_and_says_at_least
      minimum = Orchestrator::MinimumMissRate.new(no_controls: 5, pending: 24)
      outcome = pym("verify", "--andon", "10", pipeline: RecordingPipeline.new(miss_rate: minimum))

      said = "Andon cord pulled: the miss rate, at least 17.24%, is over 10% (andon).\n"

      assert_equal([1, said], [outcome.status, outcome.err])
    end

    def test_a_minimum_miss_rate_at_andon_exits_with_status_zero
      minimum = Orchestrator::MinimumMissRate.new(no_controls: 1, pending: 4)
      outcome = pym("verify", "--andon", "20", pipeline: RecordingPipeline.new(miss_rate: minimum))

      assert_equal([0, ""], [outcome.status, outcome.err])
    end

    def test_no_miss_rate_never_pulls_the_andon_cord
      assert_equal(0, pym("verify", "--andon", "20", pipeline: RecordingPipeline.new(miss_rate: nil)).status)
    end
  end
end
