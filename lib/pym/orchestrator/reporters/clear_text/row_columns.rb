# frozen_string_literal: true

require_relative "column_group"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class RowColumns
          def initialize(rows, ink)
            @rows = rows
            @ink = ink
          end

          def file
            group("", LeftColumn.new("File", @rows) { |row| "#{' ' * row.depth}#{row.name}" })
          end

          def miss_rates(*columns)
            group("% Miss rate", *columns)
          end

          def miss_rate(header, kind, &color)
            TableColumn.new(header, @rows, color:) { |row| row.rate_text(kind) }
          end

          def counts(headers)
            headers.map { |status, header| group("", count(status, header)) }
          end

          private def count(status, header)
            TableColumn.new(header, @rows) { |row| String(row.count(status)) }
          end

          private def group(name, *columns)
            ColumnGroup.new(name, @ink, *columns)
          end
        end
      end
    end
  end
end
