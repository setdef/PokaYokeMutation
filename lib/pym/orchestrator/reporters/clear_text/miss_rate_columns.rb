# frozen_string_literal: true

require_relative "row_columns"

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
            @columns = RowColumns.new(rows, ink)
            @zones = zones
          end

          def groups
            [@columns.file, miss_rates, *@columns.counts(COUNTS)]
          end

          private def miss_rates
            @columns.miss_rates(miss_rate("total", :miss_rate), miss_rate("controlled", :controlled_miss_rate))
          end

          private def miss_rate(header, kind)
            @columns.miss_rate(header, kind) { |row| @zones.color(row.miss_rate(kind)) }
          end
        end
      end
    end
  end
end
