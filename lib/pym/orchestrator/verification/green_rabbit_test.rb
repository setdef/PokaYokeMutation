# frozen_string_literal: true

require_relative "../events/green_rabbit_test_completed"
require_relative "green_rabbit_test_line"
require_relative "no_poka_yoke_error"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class GreenRabbitTest
        WORKING = "Running your unchanged code through your poka-yokes (the green rabbit test)..."
        private_constant(:WORKING)

        def initialize(config, broadcast, log, advice)
          @advice = advice
          @config = config
          @broadcast = broadcast
          @log = log
        end

        def call(isolations)
          found = @log.working(WORKING) { isolations.green_rabbit_test(@config) }
          @broadcast.call(Events::GreenRabbitTestCompleted.new(result: found))
          judged(found)
          found
        end

        private def judged(found)
          return @log.info(GreenRabbitTestLine.new(found).to_s) unless found.no_poka_yoke?
          return if @config.allow_empty

          raise(NoPokaYokeError, @advice.no_poka_yoke_cause(@config.test_runner))
        end
      end
    end
  end
end
