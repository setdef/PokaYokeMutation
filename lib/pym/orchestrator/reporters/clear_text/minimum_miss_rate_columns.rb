# frozen_string_literal: true

require_relative "row_columns"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MinimumMissRateColumns
          COUNTS = { NoControls: "# no controls", Pending: "# Pending", CompileError: "# CompileError" }
            .transform_keys(&:to_s).freeze
          private_constant(:COUNTS)

          def initialize(rows, ink)
            @columns = RowColumns.new(rows, ink)
          end

          def groups
            minimum = @columns.miss_rate("at least", :minimum_miss_rate)
            [@columns.file, @columns.miss_rates(minimum), *@columns.counts(COUNTS)]
          end
        end
      end
    end
  end
end
