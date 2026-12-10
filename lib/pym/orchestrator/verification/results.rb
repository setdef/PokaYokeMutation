# frozen_string_literal: true

require_relative "../events/red_rabbit_test_completed"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Results
        def initialize(broadcast)
          @broadcast = broadcast
          @collected = []
        end

        def add(result)
          @collected << result
          @broadcast.call(Events::RedRabbitTestCompleted.new(result:))
        end

        def add_all(results)
          results.each { |result| add(result) }
          nil
        end

        def gather(ready, recall, red_rabbit_tests)
          @broadcast.call(ready.with(reused: recall.reused))
          add_all(ready.unrun)
          recall.run_all(ready.runs, red_rabbit_tests) { |result| add(result) }
          to_a
        end

        def to_a
          @collected.sort_by { |result| result.red_rabbit.id }
        end
      end
    end
  end
end
