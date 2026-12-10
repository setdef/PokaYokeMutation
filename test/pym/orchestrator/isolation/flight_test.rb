# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "json"
require "pym/orchestrator/isolation/flight"

module PokaYokeMutation
  # One run that the orchestrator gave the fork parent, from then until the
  # parent says how its child ended, with real processes on every system.
  class FlightTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    ENDING = { exit_status: 3, signal: nil, timed_out: false, duration_ms: 1.0, errors: "" }.freeze
    private_constant(:ENDING)

    def test_a_flight_keeps_its_childs_messages_until_the_child_ends
      results = []
      flight = Orchestrator::Isolation::Flight.judged(sample_run(7)) { |result| results << result }
      said = flight.receive(JSON.parse('{"message":{"ended":true}}'))
      flight.land(flight.receive(JSON.parse(JSON.generate({ exited: ENDING }))))

      assert_equal([nil, ["RuntimeError"], [0]], [said, results.map(&:status), results.map(&:poka_yokes_completed)])
    end

    def test_a_flight_lands_only_when_told_with_its_childs_messages_and_ending
      landed = []
      flight = Orchestrator::Isolation::Flight.new(sample_run(7)) { |messages, ending| landed << [messages.ended?, ending.exit_status] }
      flight.receive(JSON.parse('{"message":{"ended":true}}'))
      ending = flight.receive(JSON.parse(JSON.generate({ exited: ENDING })))
      before = landed.dup
      flight.land(ending)

      assert_equal([[], [[true, 3]]], [before, landed])
    end

    def test_a_flight_refuses_a_line_of_a_kind_it_does_not_know
      flight = Orchestrator::Isolation::Flight.new(sample_run(7)) { nil }
      refused = %w[{"ready":true} {"forked":4242}].map do |line|
        error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { flight.receive(JSON.parse(line)) }
        error.message
      end
      kinds = %(about the child for {"red_rabbit":7}, where it writes only "message" or "exited".)

      assert_equal(%w[ready forked].map { |kind| %(The fork parent wrote "#{kind}" #{kinds}) }, refused)
    end

    def test_a_flight_refuses_an_ending_that_is_not_an_object
      flight = Orchestrator::Isolation::Flight.new(sample_run(7)) { nil }
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { flight.receive(JSON.parse('{"exited":null}')) }

      assert_equal(
        %(The fork parent wrote an ending for the child for {"red_rabbit":7} that isn't a JSON object.),
        error.message
      )
    end
  end
end
