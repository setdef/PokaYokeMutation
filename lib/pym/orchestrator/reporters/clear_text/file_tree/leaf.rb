# frozen_string_literal: true

require_relative "../../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class FileTree
          class Leaf < Data.define(:file, :names)
            def self.of(file)
              names = file.path.split(%r{[/\\]}).reject(&:empty?)
              names.map! { |name| SharedKernel::Generic::ProjectPaths::FileName.shown(name) }
              new(file, names.empty? ? [""] : names)
            end

            def statuses
              file.statuses
            end

            def below
              with(names: names.drop(1))
            end

            def trim(count)
              with(names: names.drop(count))
            end

            def folders
              names.slice(0...-1).to_a
            end

            def file?
              names.one?
            end

            # @dynamic file, names
          end
        end
      end
    end
  end
end
