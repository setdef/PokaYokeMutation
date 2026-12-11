# frozen_string_literal: true

require_relative "../incremental/observed"
require_relative "../incremental/off"
require_relative "../pending"
require_relative "../plan"
require_relative "green_rabbit_test"
require_relative "outcome"
require_relative "red_rabbit_tests"
require_relative "results"
require_relative "slowdown"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Trial
        def initialize(config, broadcast, log, incremental = Incremental::Off, advice:)
          @config = config
          @broadcast = broadcast
          @green_rabbit_test = GreenRabbitTest.new(config, broadcast, log, advice)
          @incremental = incremental
        end

        def call(isolations, instrumented)
          @broadcast.call(instrumented.read)
          found = @green_rabbit_test.call(isolations)
          found.no_poka_yoke? ? Outcome.without_poka_yoke : planned(isolations, instrumented, found)
        end

        private def planned(isolations, instrumented, found)
          ready = instrumented.planned(Plan.new(found, @config))
          return Outcome.ended_at_plan(Pending.plan(ready)) if @config.green_rabbit_test_only

          Outcome.completed(results(ready, isolations, Incremental::Observed.new(instrumented.texts, found)))
        end

        private def results(ready, isolations, observed)
          recall = @incremental.recall(ready.runs, observed)
          slowdown = Slowdown.new(observed.green_rabbit_test, @config.concurrency)
          Results.new(@broadcast).gather(ready, recall, RedRabbitTests.new(isolations:, slowdown:))
        end
      end
    end
  end
end
