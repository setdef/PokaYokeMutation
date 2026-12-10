# frozen_string_literal: true

require_relative "../../report_schema/project_file"
require_relative "../mutation_report/file_entry"
require_relative "file_tree"
require_relative "poka_yoke_line"
require_relative "poka_yoke_outcomes"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class PokaYokeTree
          ROOT_NAME = "All poka-yokes"
          private_constant(:ROOT_NAME)

          def initialize(poka_yokes, red_rabbits, ink)
            @by_path = poka_yokes.group_by { |poka_yoke| poka_yoke.file.to_s }
            @outcomes = PokaYokeOutcomes.new(red_rabbits)
            @ink = ink
          end

          def lines
            files = @by_path.keys.map { |path| MutationReport::FileEntry.new(ReportSchema::ProjectFile.new(path, ""), %w[]) }
            files.empty? ? %w[] : node_lines(FileTree.new(files, ROOT_NAME).root, 0)
          end

          private def node_lines(node, depth)
            shown = node.joined
            below = depth + 1
            [
              "#{'  ' * depth}#{shown.name}",
              *poka_yoke_lines(shown, below),
              *shown.children.flat_map { |child| node_lines(child, below) },
            ]
          end

          private def poka_yoke_lines(node, depth)
            file = node.file
            indent = "  " * depth
            Array(file && @by_path[file.path]).map { |each| "#{indent}#{PokaYokeLine.new(each, @outcomes, @ink)}" }
          end
        end
      end
    end
  end
end
