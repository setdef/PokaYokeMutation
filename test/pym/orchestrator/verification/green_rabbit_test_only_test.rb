# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/minimum_miss_rate"
require "pym/orchestrator/verification"
require "stringio"

module PokaYokeMutation
  # Checks that a pipeline with green_rabbit_test_only ends once it has planned
  # its red rabbit tests, with stand-ins for the isolation adapters, so it runs
  # on every system.
  class VerificationGreenRabbitTestOnlyTest < Minitest::Test
    Events = Orchestrator::Events
    ONLY = { green_rabbit_test_only: true }.freeze
    private_constant(:Events, :ONLY)

    parallelize_me!

    include PipelineRun
    include SampleValues

    def test_no_red_rabbit_runs_through_the_poka_yokes
      isolations = Isolations.new(found:)
      run_pipeline(isolations, options: ONLY)

      assert_equal(
        ["runtime start", "static start", "runtime green_rabbit_test", "runtime stop", "static stop"],
        isolations.calls
      )
    end

    def test_the_miss_rate_is_the_lowest_that_the_red_rabbits_with_no_controls_allow
      assert_equal(
        Orchestrator::MinimumMissRate.new(no_controls: 1, pending: 2),
        run_pipeline(Isolations.new(found:), options: ONLY)
      )
    end

    def test_the_reporters_hear_that_the_run_ended_at_the_plan_in_place_of_the_plan_and_the_results
      run_pipeline(Isolations.new(found:), options: ONLY)
      heard = [Events::SourcesRead, Events::GreenRabbitTestCompleted, Events::RunEndedAtPlan]

      assert_equal([heard, heard], @reporters.map { |reporter| reporter.events.map(&:class) })
    end

    def test_each_red_rabbit_is_pending_or_has_no_controls_in_the_order_of_the_ids
      run_pipeline(Isolations.new(found:), options: ONLY)
      results = @reporters.first.events.last.results

      assert_equal(
        [[1, "Pending"], [2, "Pending"], [3, "NoControls"]],
        results.map { |result| [result.red_rabbit.id, result.status] }
      )
    end

    def test_incremental_neither_stores_a_result_nor_says_that_it_does
      written = StringIO.new
      run_pipeline(Isolations.new(found:), options: { **ONLY, incremental: true }, warnings: written, level: "warn")

      refute_path_exists(File.join(@root, "reports"))
      assert_empty(written.string)
    end

    def test_incremental_leaves_the_stored_results_for_the_next_whole_run
      run_pipeline(Isolations.new(found:), options: { incremental: true })
      run_pipeline(Isolations.new(found:), options: { **ONLY, incremental: true })
      written = StringIO.new
      run_pipeline(Isolations.new(found:), options: { incremental: true }, warnings: written)

      assert_match(/^Reusing the stored results of 2 red rabbits from the verification of /, written.string)
    end

    def test_a_green_rabbit_test_that_found_no_poka_yoke_stops_the_run_as_it_stops_a_whole_one
      assert_raises(Orchestrator::Verification::NoPokaYokeError) do
        run_pipeline(Isolations.new(found: found_no_test), options: ONLY)
      end
    end

    def test_with_allow_empty_a_green_rabbit_test_that_found_no_poka_yoke_gives_no_miss_rate
      assert_nil(run_pipeline(Isolations.new(found: found_no_test), options: { **ONLY, allow_empty: true }))
      assert_equal([Events::SourcesRead, Events::GreenRabbitTestCompleted], @reporters.first.events.map(&:class))
    end
  end
end
