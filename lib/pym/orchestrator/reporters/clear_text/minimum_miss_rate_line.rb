# frozen_string_literal: true

require_relative "../../wording/quantity"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MinimumMissRateLine
          def initialize(metrics)
            @metrics = metrics
          end

          def to_s
            "Miss rate #{@metrics.minimum_miss_rate || 'n/a'}: #{no_controls} no controls, and #{pending} run " \
              "through your poka-yokes."
          end

          private def no_controls
            count = @metrics.of("NoControls")
            [Wording::Quantity.new(count, "red rabbit"), (count == 1) ? "has" : "have"].join(" ")
          end

          private def pending
            count = @metrics.of("Pending")
            [count, (count == 1) ? "hasn't" : "haven't"].join(" ")
          end
        end
      end
    end
  end
end
