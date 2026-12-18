# frozen_string_literal: true

require_relative("../../support/pipeline_run")
require_relative("../../support/sample_values")
require_relative("../../test_helper")
require "pym/orchestrator/configure/error"
require "pym/orchestrator/verification"
require "stringio"

module PokaYokeMutation
  # Checks how the pipeline composes the stages and owns what a run starts,
  # with stand-ins for the isolation adapters, so it runs on every system.
  class VerificationTest < Minitest::Test
    parallelize_me!

    include PipelineRun
    include SampleValues

    def test_the_miss_rate_counts_every_red_rabbit
      assert_equal(Orchestrator::MissRate.new(misses: 2, detected: 1), run_pipeline(Isolations.new(found:)))
    end

    def test_the_isolations_get_a_pulse_that_publishes_a_beat_to_every_reporter_when_they_beat_it
      verification(Isolations.new(found:, beats: true), pulse_seconds: 0).call(config)

      beats = @reporters.map { |reporter| reporter.events.grep(Orchestrator::Events::PulseBeat).size }

      assert_equal([1, 1], beats)
    end

    def test_the_pulse_publishes_nothing_before_it_is_due
      verification(Isolations.new(found:, beats: true), pulse_seconds: 3600).call(config)

      assert_empty(@reporters.first.events.grep(Orchestrator::Events::PulseBeat))
    end

    def test_the_runtime_adapter_runs_the_green_rabbit_test_and_runtime_red_rabbits_and_the_static_adapter_static_ones
      isolations = Isolations.new(found:)
      run_pipeline(isolations)

      calls = ["runtime start", "static start", "runtime green_rabbit_test", "runtime run_all 1", "static run_all 2"]

      assert_equal([*calls, "runtime stop", "static stop"], isolations.calls)
    end

    def test_a_red_rabbit_test_that_ran_past_its_time_limit_runs_once_and_its_red_rabbit_has_the_status_timeout
      isolations = Isolations.new(found:, runtime_statuses: { 1 => "Timeout" })
      run_pipeline(isolations)

      assert_equal(["runtime run_all 1"], isolations.calls.grep(/\Aruntime run_all/))
      assert_equal("Timeout", @reporters.first.events.last.results.first.status)
    end

    def test_every_reporter_receives_each_event_in_the_order_the_run_publishes_it
      run_pipeline(Isolations.new(found:))
      first, second = @reporters.map { |reporter| reporter.events.map(&:class) }
      events = Orchestrator::Events
      completed = [events::RedRabbitTestCompleted] * 3
      before = [events::SourcesRead, events::GreenRabbitTestCompleted, events::PlanReady]

      assert_equal([*before, *completed, events::RunCompleted], first)
      assert_equal(first, second)
    end

    def test_the_red_rabbits_that_did_not_run_are_run_through_the_poka_yokes_first
      run_pipeline(Isolations.new(found:))
      completed = @reporters.first.events.grep(Orchestrator::Events::RedRabbitTestCompleted)

      assert_equal([3, 1, 2], completed.map { |event| event.result.red_rabbit.id })
    end

    def test_the_run_completes_with_every_result_in_the_order_of_the_ids
      run_pipeline(Isolations.new(found:))
      completed = @reporters.first.events.last.results

      statuses = completed.map { |result| [result.red_rabbit.id, result.status] }

      assert_equal([[1, "Rejected"], [2, "FalselyAccepted"], [3, "NoControls"]], statuses)
    end

    def test_the_green_rabbit_test_and_the_plan_reach_the_reporters_as_they_were_found
      run_pipeline(Isolations.new(found:))
      green_rabbit_test, plan = @reporters.first.events.drop(1).first(2)

      assert_equal(found, green_rabbit_test.result)
      assert_equal([[1, false], [2, true]], plan.runs.map { |run| [run.red_rabbit.id, run.static] })
    end

    def test_the_reporters_hear_the_text_of_each_file_that_the_instrumenter_read_before_the_green_rabbit_test
      run_pipeline(Isolations.new(found:))
      read = @reporters.first.events.first

      assert_equal(
        [Orchestrator::Events::SourcesRead, ["lib/cart.rb"], [File.binread(File.join(@root, "lib/cart.rb"))]],
        [read.class, read.texts.keys, read.texts.values]
      )
    end

    def test_the_isolations_get_the_instrumented_source_of_each_file
      isolations = Isolations.new(found:)
      run_pipeline(isolations)

      path, source = isolations.sources.first

      assert_equal([File.join(@root, "lib/cart.rb"), true], [path, source.include?("PokaYokeMutation::Active")])
    end

    def test_the_isolations_are_closed_after_the_run
      isolations = Isolations.new(found:)
      run_pipeline(isolations)

      refute_predicate(isolations, :open?)
    end

    def test_an_interrupt_stops_both_adapters_and_closes_the_isolations_before_it_ends_the_run
      isolations = Isolations.new(found:, raises: Interrupt)

      assert_raises(Interrupt) { run_pipeline(isolations) }
      assert_equal(["runtime stop", "static stop"], isolations.calls.last(2))
      refute_predicate(isolations, :open?)
    end

    def test_an_interrupted_run_never_completes_and_ends_with_the_interrupt
      assert_raises(Interrupt) { run_pipeline(Isolations.new(found:, raises: Interrupt)) }
      events = Orchestrator::Events

      planned = [events::SourcesRead, events::GreenRabbitTestCompleted, events::PlanReady]

      assert_equal([*planned, events::RedRabbitTestCompleted, events::RunAborted], @reporters.first.events.map(&:class))
      assert_instance_of(Interrupt, @reporters.first.events.last.error)
    end

    def test_a_green_rabbit_test_that_found_a_poka_yoke_goes_on_whatever_allow_empty_holds
      [true, false].each do |allow_empty|
        miss_rate = run_pipeline(Isolations.new(found:), options: { allow_empty: })

        assert_equal(Orchestrator::MissRate.new(misses: 2, detected: 1), miss_rate)
      end
    end
  end
end
