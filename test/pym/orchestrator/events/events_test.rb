# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/events"

module PokaYokeMutation
  # Checks that each domain event holds what its stage publishes and compares by
  # value.
  class EventsTest < Minitest::Test
    Events = Orchestrator::Events
    private_constant(:Events)

    parallelize_me!

    include SampleValues

    def test_a_green_rabbit_test_completed_holds_the_green_rabbit_test_result
      assert_equal(
        green_rabbit_test_result,
        Events::GreenRabbitTestCompleted.new(result: green_rabbit_test_result).result
      )
    end

    def test_a_plan_ready_holds_the_runs_and_the_red_rabbits_that_wont_run
      event = Events::PlanReady.new(runs: [red_rabbit_test], unrun: [red_rabbit_result(status: "NoControls")])

      assert_equal([[red_rabbit_test], [red_rabbit_result(status: "NoControls")]], [event.runs, event.unrun])
    end

    def test_a_sources_read_holds_the_text_of_each_file_by_its_name
      texts = { :"lib/cart.rb" => "class Cart\nend\n" }

      assert_equal(texts, Events::SourcesRead.new(texts:).texts)
    end

    def test_a_red_rabbit_test_completed_holds_the_result
      assert_equal(red_rabbit_result, Events::RedRabbitTestCompleted.new(result: red_rabbit_result).result)
    end

    def test_a_run_completed_holds_every_result
      results = [red_rabbit_result, red_rabbit_result(status: "FalselyAccepted")]

      assert_equal(results, Events::RunCompleted.new(results:).results)
    end

    def test_a_run_ended_at_plan_holds_the_result_so_far_of_every_red_rabbit
      results = [Orchestrator::Pending.of(red_rabbit_test), red_rabbit_result(status: "NoControls")]

      assert_equal(results, Events::RunEndedAtPlan.new(results:).results)
    end

    def test_a_run_aborted_holds_the_error_that_stopped_the_run
      error = RuntimeError.new("boom")

      assert_same(error, Events::RunAborted.new(error:).error)
    end

    def test_events_with_equal_members_are_equal
      event = Events::RedRabbitTestCompleted.new(red_rabbit_result)

      assert_equal(event, Events::RedRabbitTestCompleted.new(result: red_rabbit_result))
    end

    def test_events_with_different_members_differ
      event = Events::RedRabbitTestCompleted.new(red_rabbit_result)

      refute_equal(event, Events::RedRabbitTestCompleted.new(red_rabbit_result(status: "FalselyAccepted")))
    end

    def test_events_of_different_kinds_differ
      event = Events::RedRabbitTestCompleted.new(red_rabbit_result)

      refute_equal(event, Events::GreenRabbitTestCompleted.new(red_rabbit_result))
    end
  end
end
