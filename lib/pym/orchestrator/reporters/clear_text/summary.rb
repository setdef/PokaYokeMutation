# frozen_string_literal: true

require_relative "../../wording/two_decimals"
require_relative "file_tree"
require_relative "miss_rate_line"
require_relative "miss_rate_table"
require_relative "misses"
require_relative "poka_yoke_tree"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class Summary
          NONE_RAN = "Ran 0 red rabbits through your poka-yokes."
          private_constant(:NONE_RAN)

          def initialize(report, ink:, zones:)
            @report = report
            @ink = ink
            @zones = zones
          end

          def to_s
            rows = FileTree.new(@report.file_entries).rows
            table = MissRateTable.new(rows, ink: @ink, zones: @zones)
            line = MissRateLine.new(@report.miss_rate, zones: @zones, ink: @ink)
            "#{['', *poka_yokes, '', *undetected(rows), average, table, line].join("\n")}\n"
          end

          private def poka_yokes
            PokaYokeTree.new(@report.poka_yokes, @report.red_rabbits, @ink).lines
          end

          private def undetected(rows)
            Misses.new(@report.poka_yoke_names, @ink).lines(rows.filter_map(&:file))
          end

          private def average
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
