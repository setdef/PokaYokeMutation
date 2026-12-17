# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "flight"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Flights
        ENDED = "The fork parent ended before it reported the end of %<count>d of the children that pym gave it " \
          "to fork."
        STRAY = "The fork parent wrote %<key>s, about a child that pym isn't waiting on."
        private_constant(:ENDED, :STRAY)

        def initialize(parent, window, pulse = SharedKernel::Generic::Processes::Pulse.silent)
          @parent = parent
          @window = window
          @pulse = pulse
          @flights = {}
        end

        def run(flights)
          waiting = flights.dup
          until waiting.empty? && @flights.empty?
            # At most the window's number of flights are in the parent at once, so
            # the parent forks at most that many children.
            dispatch(waiting.shift) while @flights.size < @window && waiting.any?
            receive
          end
          # The workers that wait for another red rabbit test end before anything else takes their
          # slots, such as the fresh processes of the static red rabbits.
          @parent.retire
        end

        def stop
          # Only the parent: each child's keeper kills the child's group once the parent has ended,
          # and the orchestrator, which reaps no child, can't know whether a child's ID still names
          # its group.
          @parent.stop
          nil
        end

        private def dispatch(flight)
          run = flight.run
          @flights[run.relay_key] = flight
          @parent.give(run)
        end

        private def receive
          object = @parent.receive(@pulse) or
            raise(SharedKernel::Protocol::RunMessages::Error, format(ENDED, count: @flights.size))
          # Whatever isn't a kind of line that a flight takes is the relay key of the flight that the
          # line is about.
          key = object.except(*Flight::KINDS)
          flight = flight(key)
          ending = flight.receive(object.slice(*Flight::KINDS)) or return
          land(key, flight, ending)
        end

        private def land(key, flight, ending)
          # Out of the set before it lands, so that a landing that raises leaves no ended child for
          # stop to kill.
          @flights.delete(key)
          flight.land(ending)
        end

        private def flight(key)
          @flights[key] or raise(SharedKernel::Protocol::RunMessages::Error, format(STRAY, key: JSON.generate(key)))
        end
      end
    end
  end
end
