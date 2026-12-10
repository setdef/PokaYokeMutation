# frozen_string_literal: true

require_relative "fit"
require_relative "unusable"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Matching
        MISMATCHED = "the stored results don't match the red rabbits that pym plans to run through your poka-yokes"
        private_constant(:MISMATCHED)

        def initialize(results, runs)
          @results = results
          @runs = runs
          @by_red_rabbit = results.to_h { |stored| [stored.result.red_rabbit.id, stored] }
        end

        def kept
          found = @runs.filter_map { |run| fitting(run) }
          # Each stored result has to fit a red rabbit test of its own; a red rabbit test may have none.
          raise(Unusable, MISMATCHED) unless found.size == @results.size

          found
        end

        def rest
          @runs.reject { |run| fitting(run) }
        end

        def fitting(run)
          stored = @by_red_rabbit[run.red_rabbit.id]
          stored if stored && Fit.new(run, stored.result).fits?
        end
      end
    end
  end
end
