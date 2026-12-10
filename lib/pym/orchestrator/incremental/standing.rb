# frozen_string_literal: true

require_relative "matching"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Standing
        def initialize(results, changes, runs)
          @matching = Matching.new(results, runs)
          @changes = changes
          @runs = runs
        end

        def kept
          found.values.compact
        end

        def rest
          found.filter_map { |run, stored| run unless stored }
        end

        private def found
          @found ||= @runs.to_h { |run| [run, standing(run)] }
        end

        private def standing(run)
          # A static red rabbit runs through every poka-yoke, so a changed one is always among them.
          # Any other runs through its controls alone.
          @matching.fitting(run) unless run.static || @changes.reach?(run.poka_yoke_ids)
        end
      end
    end
  end
end
