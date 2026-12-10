# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ForkableRuns
        STATIC = "Red rabbit %<id>p is static, so pym runs it through the poka-yokes in a fresh process, " \
          "which loads your code with the red rabbit active. A child of the fork parent has your code loaded already."
        REPEATED = "Red rabbit %<id>p appears more than once among the red rabbits for the fork parent, " \
          "and the fork parent tells its children apart by red rabbit ID."
        private_constant(:STATIC, :REPEATED)

        def initialize(runs)
          @runs = runs
        end

        def checked
          static = @runs.find(&:static)
          raise(ArgumentError, format(STATIC, id: static.red_rabbit.id)) if static

          refuse_repeats
          @runs
        end

        private def refuse_repeats
          ids = @runs.map { |run| run.red_rabbit.id }
          repeated = ids.find { |id| ids.count(id) > 1 }
          raise(ArgumentError, format(REPEATED, id: repeated)) if repeated
        end
      end
    end
  end
end
