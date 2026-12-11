# frozen_string_literal: true

require_relative "../../wording/two_decimals"
require_relative "miss_rate_columns"
require_relative "miss_rate_line"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class WholeReading
          NONE_RAN = "Ran 0 red rabbits through your poka-yokes."
          private_constant(:NONE_RAN)

          def initialize(report, zones:, ink:)
            @report = report
            @zones = zones
            @ink = ink
          end

          def average
            [average_line]
          end

          def columns(rows)
            MissRateColumns.new(rows, zones: @zones, ink: @ink)
          end

          def line
            MissRateLine.new(@report.miss_rate, zones: @zones, ink: @ink).to_s
          end

          private def average_line
            count = @report.red_rabbit_count
            return NONE_RAN if count.zero?

            average = Wording::TwoDecimals.of(@report.poka_yokes_completed.fdiv(count))
            "Ran #{average} poka-yokes per red rabbit on average."
          end
        end
      end
    end
  end
end
