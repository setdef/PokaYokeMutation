# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/mutation_server/frames"
require "pym/orchestrator/mutation_server/hangup"

module PokaYokeMutation
  # Checks that a run stops as a signal stops it once the client's input ends,
  # and that what the client sent before stays for the next request.
  class MutationServerHangupTest < Minitest::Test
    parallelize_me!

    # Records each stop.
    class Signals
      attr_reader :stops

      def initialize
        @stops = []
      end

      def stop(name)
        @stops << name
      end
    end

    def test_an_open_input_stops_nothing_and_its_messages_wait_for_the_next_request
      reader, writer = IO.pipe
      writer.write("Content-Length: 2\r\n\r\n{}")
      frames = Orchestrator::MutationServer::Frames.new(reader)
      signals = Signals.new
      Orchestrator::MutationServer::Hangup.new(frames, signals).call(:event)

      assert_equal([[], "{}"], [signals.stops, frames.next.text])
    ensure
      reader&.close
      writer&.close
    end

    def test_the_end_of_the_input_stops_the_run_once_as_term_stops_it
      reader, writer = IO.pipe
      writer.close
      signals = Signals.new
      hangup = Orchestrator::MutationServer::Hangup.new(Orchestrator::MutationServer::Frames.new(reader), signals)
      2.times { hangup.call(:event) }

      assert_equal(["TERM"], signals.stops)
    ensure
      reader&.close
    end
  end
end
