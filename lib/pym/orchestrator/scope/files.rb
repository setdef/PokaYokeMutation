# frozen_string_literal: true

require "pathname"
require_relative "../../shared_kernel/generic/project_paths/boundary"
require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/project_paths/matched_path"
require_relative "../../shared_kernel/generic/project_paths/selected_paths"

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Files
        def initialize(root, patterns)
          @root = File.absolute_path(root)
          @patterns = patterns
        end

        def to_a
          SharedKernel::Generic::ProjectPaths::Boundary.new(@root).keep_inside(selected.map { |whole| relative(whole) })
        end

        private def selected
          wholes = SharedKernel::Generic::ProjectPaths::SelectedPaths.new(@root, @patterns).to_a
          wholes.select { |whole| SharedKernel::Generic::ProjectPaths::MatchedPath.new(whole).selectable? }
        end

        private def relative(whole)
          # Pathname raises for a name that isn't valid UTF-8, and File.absolute_path
          # for two names with a letter outside ASCII in two encodings, so the
          # names are bytes while they are worked on.
          path = Pathname.new(whole).relative_path_from(Pathname.new(@root.b)).to_s
          SharedKernel::Generic::ProjectPaths::FileName.of(path)
        end
      end
    end
  end
end
