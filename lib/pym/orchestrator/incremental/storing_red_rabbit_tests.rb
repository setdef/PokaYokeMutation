# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class StoringRedRabbitTests
        UNSTORED = "RuntimeError"
        private_constant(:UNSTORED)

        def initialize(store, evidence, kept = [])
          @store = store
          @evidence = evidence
          @kept = kept
          @results = []
        end

        def run_all(runs, red_rabbit_tests, &)
          # Checked before the first result, so that pym can store the result of every red rabbit
          # that it runs through the poka-yokes.
          @store.check
          each_result(runs, red_rabbit_tests, &)
          @store.write(@evidence, @results, @kept)
        rescue SignalException
          # Each result came in before the signal's exception, which Ruby raises as soon as the
          # handler runs, so the red rabbit test behind it ended before the stop.
          @store.keep(@evidence, @results, @kept)
          raise
        end

        private def each_result(runs, red_rabbit_tests)
          @kept.each { |stored| yield(stored.marked) }
          red_rabbit_tests.run_all(runs) do |result|
            # A service that signals every process of a job ends the red rabbit tests in flight, and
            # a test runner that turns the signal into an exit gives them RuntimeError. That status
            # then says something about the process, not the code, so it isn't stored.
            @results << result unless result.status == UNSTORED
            yield(result)
          end
        end
      end
    end
  end
end
