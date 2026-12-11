# frozen_string_literal: true

require_relative "minimum_miss_rate_columns"
require_relative "minimum_miss_rate_line"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MinimumReading
          def initialize(report, ink)
            @report = report
            @ink = ink
          end

          def average
            Array(nil)
          end

          def columns(rows)
            MinimumMissRateColumns.new(rows, @ink)
          end

          def line
            MinimumMissRateLine.new(@report.metrics).to_s
          end
        end
      end
    end
  end
end
