# frozen_string_literal: true

require_relative("../../test_helper")
require_relative "sample_runs"

module PokaYokeMutation
  module Testing
    # A `PokaYokeMutation::SharedKernel::Protocol::_TestObserver` that records each event it hears, with how many
    # sample tests had recorded a run in `SampleRuns` by then. The count shows
    # whether the observer heard a test start before the test ran, and finish
    # after it. `events` lists each, oldest first, as `[:started, id, count]` or
    # `[:finished, id, count]`.
    class Observer
      attr_reader :events

      def initialize
        @events = []
      end

      def poka_yoke_started(poka_yoke)
        @events << [:started, poka_yoke.id, SampleRuns.count]
      end

      def poka_yoke_finished(result)
        @events << [:finished, result.poka_yoke.id, SampleRuns.count]
      end
    end
  end
end
