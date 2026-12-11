# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class MissRateTable
          def initialize(rows, columns)
            @rows = rows
            @groups = columns.groups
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
