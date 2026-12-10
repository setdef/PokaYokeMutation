# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Baselines
        STRANGER = "pym got the result of a run with the ID %<id>s, which isn't one of the runs that it started " \
          "to measure how much runs at once slow each other."
        private_constant(:STRANGER)

        def initialize(baselines)
          @by_red_rabbit = baselines.to_h { |baseline| [baseline.run.red_rabbit, baseline] }
        end

        def measured(isolation)
          # @type var factors: Array[Float]
          factors = []
          isolation.run_all(@by_red_rabbit.values.map(&:run)) { |result| factors.concat(slowdown(result)) }
          # Runs that share the processors fairly slow each other at most as
          # many times as there are of them, so the factor stops there, even for
          # a poka-yoke whose time in the green rabbit test is too short to
          # measure against.
          [*factors, 1.0].max.clamp(1.0, Float(@by_red_rabbit.size)) if factors.any?
        end

        private def slowdown(result)
          red_rabbit = result.red_rabbit
          baseline = @by_red_rabbit[red_rabbit] or raise(ArgumentError, format(STRANGER, id: red_rabbit.id))
          baseline.slowdown(result)
        end
      end
    end
  end
end
