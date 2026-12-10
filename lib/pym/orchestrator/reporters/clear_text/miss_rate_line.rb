# frozen_string_literal: true

require_relative "../../wording/two_decimals"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MissRateLine
          NONE = "Miss rate n/a: 0 red rabbits detected or missed."
          private_constant(:NONE)

          def initialize(miss_rate, zones:, ink:)
            @miss_rate = miss_rate
            @zones = zones
            @ink = ink
          end

          def to_s
            miss_rate = @miss_rate
            return NONE unless miss_rate

            zone = @zones.zone(miss_rate)
            @ink.paint(zone, "Miss rate #{Wording::TwoDecimals.of(miss_rate.percent)}%, in the #{zone} zone.")
          end
        end
      end
    end
  end
end
