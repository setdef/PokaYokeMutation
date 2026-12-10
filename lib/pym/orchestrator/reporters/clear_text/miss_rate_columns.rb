# frozen_string_literal: true

require_relative "column_group"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MissRateColumns
          COUNTS = {
            rejected: "# rejected",
            timeout: "# Timeout",
            falsely_accepted: "# falsely accepted",
            no_controls: "# no controls",
            compile_errors: "# CompileError",
            runtime_errors: "# RuntimeError",
          }.freeze
          private_constant(:COUNTS)

          def initialize(rows, zones:, ink:)
            @rows = rows
            @zones = zones
            @ink = ink
          end

          def groups
            [file, miss_rates, *counts]
          end

          private def group(name, *columns)
            ColumnGroup.new(name, @ink, *columns)
          end

          private def file
            group("", LeftColumn.new("File", @rows) { |row| "#{' ' * row.depth}#{row.name}" })
          end

          private def miss_rates
            group("% Miss rate", miss_rate("total", :miss_rate), miss_rate("controlled", :controlled_miss_rate))
          end

          private def miss_rate(header, kind)
            TableColumn.new(header, @rows, color: -> (row) { zone(row, kind) }) { |row| row.rate_text(kind) }
          end

          private def zone(row, kind)
            @zones.color(row.miss_rate(kind))
          end

          private def counts
            COUNTS.map { |member, header| count(member, header) }
          end

          private def count(member, header)
            group("", TableColumn.new(header, @rows) { |row| String(row.count(member)) })
          end
        end
      end
    end
  end
end
