# frozen_string_literal: true

require_relative "miss_rate_columns"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MissRateTable
          def initialize(rows, zones:, ink:)
            @rows = rows
            @groups = MissRateColumns.new(rows, zones:, ink:).groups
          end

          def to_s
            rule = draw(&:lines)
            [draw(&:line), draw(&:header), draw(&:headings), rule, *body, rule].join("\n")
          end

          private def draw(&)
            "#{@groups.map(&).join('|')}|"
          end

          private def body
            @rows.map { |row| line_of(row) }
          end

          private def line_of(row)
            draw { |group| group.cells(row) }
          end
        end
      end
    end
  end
end
