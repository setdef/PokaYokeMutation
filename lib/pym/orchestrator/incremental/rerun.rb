# frozen_string_literal: true

require_relative "storing_red_rabbit_tests"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Rerun
        LINE = "Running every red rabbit through your poka-yokes, and storing the results in %<file>s: %<reason>s."
        private_constant(:LINE)

        def initialize(store, evidence, reason)
          @store = store
          @evidence = evidence
          @reason = reason
        end

        def line
          format(LINE, file: Store::FILE_NAME, reason: @reason)
        end

        def reused
          []
        end

        def run_all(runs, red_rabbit_tests, &)
          StoringRedRabbitTests.new(@store, @evidence).run_all(runs, red_rabbit_tests, &)
        end
      end
    end
  end
end
