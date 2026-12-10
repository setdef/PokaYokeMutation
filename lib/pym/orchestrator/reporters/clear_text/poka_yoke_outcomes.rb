# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class PokaYokeOutcomes
          class Outcome < Data.define(:rejected, :control_of)
            def style
              return [:green_bright, "✓", "rejected #{rejected}"] if rejected.positive?
              return [:blue_bright, "~", "control of #{control_of}"] if control_of.positive?

              [:red_bright, "✘", "control of 0"]
            end

            # @dynamic rejected, control_of
          end

          def initialize(red_rabbits)
            @rejected = red_rabbits.flat_map(&:rejected_by).tally
            @controls = red_rabbits.flat_map(&:controls).tally
          end

          def of(id)
            Outcome.new(rejected: @rejected.fetch(id, 0), control_of: @controls.fetch(id, 0))
          end
        end
      end
    end
  end
end
