# frozen_string_literal: true

require_relative("../settings")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class ZoneOrder
          YELLOW = "zone.yellow"
          RED = "zone.red"
          private_constant(:YELLOW, :RED)

          def initialize(merged)
            @yellow = Settings.effective(merged, YELLOW)
            @red = Settings.effective(merged, RED)
          end

          def to_a
            inverted? ? [message] : []
          end

          private def inverted?
            return false unless [@yellow, @red].all?(&:valid?)

            yellow = @yellow.value
            red = @red.value
            yellow.is_a?(Numeric) && red.is_a?(Numeric) && yellow > red
          end

          private def message
            "#{@yellow.mention} is #{@yellow.value}, which is above #{@red.mention} (#{@red.value}). " \
              "\"#{YELLOW}\" can't be above \"#{RED}\"."
          end
        end
      end
    end
  end
end
