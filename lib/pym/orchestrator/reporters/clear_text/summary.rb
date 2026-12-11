# frozen_string_literal: true

require_relative "file_tree"
require_relative "miss_rate_table"
require_relative "misses"
require_relative "poka_yoke_tree"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class Summary
          def initialize(report, reading, ink)
            @report = report
            @reading = reading
            @ink = ink
          end

          def to_s
            rows = FileTree.new(@report.file_entries).rows
            table = MissRateTable.new(rows, @reading.columns(rows))
            "#{['', *poka_yokes, '', *undetected(rows), *@reading.average, table, @reading.line].join("\n")}\n"
          end

          private def poka_yokes
            PokaYokeTree.new(@report.poka_yokes, @report.red_rabbits, @ink).lines
          end

          private def undetected(rows)
            Misses.new(@report.poka_yoke_names, @ink).lines(rows.filter_map(&:file))
          end
        end
      end
    end
  end
end
