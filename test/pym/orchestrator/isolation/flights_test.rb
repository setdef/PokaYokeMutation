# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "json"
require "pym/orchestrator/isolation/flights"

module PokaYokeMutation
  # The runs that the orchestrator gives the fork parent, against a stand-in
  # parent that answers from a script, so that the tests run on every system.
  class FlightsTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    ENDING = { exit_status: 0, signal: nil, timed_out: false, duration_ms: 1.0, errors: "" }.freeze
    private_constant(:ENDING)

    # Answers the oldest run it was given with how its child ended, and counts
    # the runs that were in it at once.
    class Parent
      attr_reader :most, :stopped, :pulses, :retired

      def initialize
        @given = []
        @pulses = []
        @most = 0
        @stopped = false
        @retired = 0
      end

      def retire
        @retired += 1
        nil
      end

      def give(run)
        @given << run.red_rabbit.id
        @most = [@most, @given.size].max
        nil
      end

      def receive(pulse)
        @pulses << pulse
        id = @given.shift or return
        JSON.parse(JSON.generate({ red_rabbit: id, exited: ENDING }))
      end

      def stop
        @stopped = true
      end
    end
    private_constant(:Parent)

    def test_the_parent_never_holds_more_runs_than_the_window
      parent = Parent.new
      results = []
      flights = (1..5).map { |id| Orchestrator::Isolation::Flight.judged(sample_run(id)) { |result| results << result } }
      Orchestrator::Isolation::Flights.new(parent, 2).run(flights)

      assert_equal([2, 5], [parent.most, results.size])
    end

    def test_the_parent_retires_its_waiting_workers_once_every_flight_has_landed
      parent = Parent.new
      flights = (1..3).map { |id| Orchestrator::Isolation::Flight.judged(sample_run(id)) { nil } }
      Orchestrator::Isolation::Flights.new(parent, 2).run(flights)

      assert_equal(1, parent.retired)
    end

    def test_every_wait_for_the_parent_has_the_pulse
      parent = Parent.new
      pulse = SharedKernel::Generic::Processes::Pulse.silent
      flights = (1..2).map { |id| Orchestrator::Isolation::Flight.judged(sample_run(id)) { nil } }
      Orchestrator::Isolation::Flights.new(parent, 2, pulse).run(flights)

      assert_equal([pulse, pulse], parent.pulses)
    end

    # Ends at its first read, with a run in flight, as a parent that dies
    # does.
    class DyingParent < Parent
      def receive(_pulse)
        nil
      end
    end
    private_constant(:DyingParent)

    def test_stopping_after_the_parent_ended_with_a_run_in_flight_stops_only_the_parent
      parent = DyingParent.new
      flights = Orchestrator::Isolation::Flights.new(parent, 1)
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { flights.run([Orchestrator::Isolation::Flight.new(sample_run(7)) { nil }]) }

      assert_nil(flights.stop)
      assert(parent.stopped)
    end

    def test_a_parent_that_ends_with_a_run_in_flight_raises_an_error_that_counts_the_children_it_left
      flights = Orchestrator::Isolation::Flights.new(DyingParent.new, 1)
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { flights.run([Orchestrator::Isolation::Flight.new(sample_run(7)) { nil }]) }

      assert_equal(
        "The fork parent ended before it reported the end of 1 of the children that pym gave it to fork.",
        error.message
      )
    end

    # Answers every read with the ending of a red rabbit that it was never
    # given.
    class StrayParent < Parent
      def receive(_pulse)
        JSON.parse(JSON.generate({ red_rabbit: 99, exited: ENDING }))
      end
    end
    private_constant(:StrayParent)

    def test_a_line_about_a_child_that_pym_does_not_wait_on_is_refused
      flights = Orchestrator::Isolation::Flights.new(StrayParent.new, 1)
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { flights.run([Orchestrator::Isolation::Flight.new(sample_run(7)) { nil }]) }

      assert_equal(
        'The fork parent wrote {"red_rabbit":99}, about a child that pym isn\'t waiting on.',
        error.message
      )
    end
  end
end
