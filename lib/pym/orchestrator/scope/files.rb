# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary"
require_relative "../../shared_kernel/generic/project_paths/glob_pattern"
require_relative "../../shared_kernel/generic/project_paths/matched_path"
require_relative "names"

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Files
        LEAVE_OUT = "!"
        private_constant(:LEAVE_OUT)

        def initialize(root, patterns)
          @root = File.absolute_path(root)
          @names = Names.new(@root)
          @patterns = patterns
        end

        def to_a
          selected = @patterns.each_with_object([]) { |pattern, paths| apply(pattern, paths) }
          selected.uniq!
          SharedKernel::Generic::ProjectPaths::Boundary.new(@root).keep_inside(selected.sort!)
        end

        private def apply(pattern, selected)
          left_out = pattern.delete_prefix(LEAVE_OUT)
          return selected.concat(matches(pattern)) if left_out == pattern

          # The same Dir.glob that selects files finds the ones to leave out, so
          # that a pattern reads the case of letters, here and everywhere, as the
          # system does.
          selected.replace(selected - listed(left_out).map { |whole| @names.relative(whole) })
        end

        private def matches(pattern)
          listed(pattern).filter_map do |whole|
            @names.relative(whole) if SharedKernel::Generic::ProjectPaths::MatchedPath.new(whole).selectable?
          end
        end

        private def listed(pattern)
          SharedKernel::Generic::ProjectPaths::GlobPattern.new(pattern).listed(@names.glob_base(pattern)).map { |path| @names.whole(path) }
        end
      end
    end
  end
end
