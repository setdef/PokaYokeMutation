# frozen_string_literal: true

require_relative "../wording/quantity"
require_relative "stored_result"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Reused
        LINE = "Reusing the stored results of %<count>s from %<origin>s: none of the files, options, or Ruby " \
          "that those results rest on has changed, so pym doesn't run those red rabbits through your poka-yokes again."
        private_constant(:LINE)

        def initialize(results, shown_at)
          @results = results
          @shown_at = shown_at
        end

        def line
          count = Wording::Quantity.new(@results.size, "red rabbit")
          format(LINE, count:, origin: StoredResult.origin(@results, @shown_at))
        end

        def reused
          @results.map { |stored| stored.result.red_rabbit.id }
        end

        def run_all(_runs, _red_rabbit_tests)
          @results.each { |stored| yield(stored.marked) }
          nil
        end
      end
    end
  end
end
