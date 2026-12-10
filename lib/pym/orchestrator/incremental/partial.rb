# frozen_string_literal: true

require_relative "../wording/quantity"
require_relative "stored_result"
require_relative "storing_red_rabbit_tests"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Partial
        LINE = "Reusing the stored results of %<count>s from %<origin>s, running %<red_rabbits>s through your " \
          "poka-yokes, and storing the results in %<file>s: %<why>s."
        FRESH = "Running %<red_rabbits>s through your poka-yokes, and storing the results in %<file>s: %<why>s."
        private_constant(:LINE, :FRESH)

        def self.line(split, since, why)
          red_rabbits = Wording::Quantity.new(split.rest.size, "red rabbit")
          running = { red_rabbits:, file: Store::FILE_NAME, why: format(why, when: since) }
          kept = split.kept
          kept.empty? ? format(FRESH, **running) : format(LINE, **reused(kept, since), **running)
        end

        def initialize(store, evidence, split, since, why)
          kept = split.kept
          @storing = StoringRedRabbitTests.new(store, evidence, kept)
          @rest = split.rest
          @line = Partial.line(split, since, why)
          @reused = kept.map { |stored| stored.result.red_rabbit.id }
        end

        attr_reader :line, :reused

        def run_all(_runs, red_rabbit_tests, &)
          @storing.run_all(@rest, red_rabbit_tests, &)
        end

        def self.reused(kept, since)
          { count: Wording::Quantity.new(kept.size, "red rabbit"), origin: StoredResult.origin(kept, since) }
        end
        private_class_method(:reused)

        # @dynamic line, reused
      end
    end
  end
end
