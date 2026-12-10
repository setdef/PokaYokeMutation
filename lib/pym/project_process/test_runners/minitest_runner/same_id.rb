# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        class SameId
          MESSAGE = "Two poka-yokes have the ID %<id>p%<where>s. Minitest runs both, but pym names a poka-yoke " \
            "by its class and its method, and by its file only to tell it from a poka-yoke in another file, " \
            "so it can't tell which one the ID stands for. " \
            "Give one of the two classes or describe blocks another name, " \
            "or, in a describe block, change the text of one of the two it blocks."
          LOCATIONS = ["", ", in %s", ", in %s and %s"].freeze
          private_constant(:LOCATIONS, :MESSAGE)

          def initialize(earlier, later)
            @poka_yokes = [earlier, later]
          end

          def message
            format(MESSAGE, id: @poka_yokes.last.id, where:)
          end

          private def where
            files = @poka_yokes.filter_map(&:file).to_set { |file| SharedKernel::Generic::ProjectPaths::FileName.shown(file) }
            format(LOCATIONS[files.size], *files.to_a)
          end
        end
      end
    end
  end
end
