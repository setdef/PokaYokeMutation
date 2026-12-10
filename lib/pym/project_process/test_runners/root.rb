# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary"
require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/project_paths/glob_pattern"
require_relative "../helper_refusal"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class Root
        def initialize(path)
          @path = File.expand_path(path)
        end

        def expand(path)
          File.expand_path(path, @path)
        end

        def files(patterns)
          # As bytes, because a name that isn't valid UTF-8 and a root with a
          # letter outside ASCII make File.join raise otherwise.
          found = patterns.flat_map { |pattern| SharedKernel::Generic::ProjectPaths::GlobPattern.new(pattern).listed(@path) }
          names = found.map { |path| SharedKernel::Generic::ProjectPaths::FileName.of(whole(path.b)) }
          keep_inside(names.sort!.uniq)
        end

        def keep_inside(paths)
          SharedKernel::Generic::ProjectPaths::Boundary.new(@path).keep_inside(paths)
        end

        def keep_helper_inside(paths)
          SharedKernel::Generic::ProjectPaths::Boundary.new(@path, refusals: ProjectProcess::HelperRefusal).keep_inside(paths)
        end

        def relative(path)
          SharedKernel::Generic::ProjectPaths::FileName.of(
            prefixes.reduce(path.b) { |acc, elem| acc.delete_prefix(elem) }
          )
        end

        private def whole(path)
          File.absolute_path?(path) ? path : File.join(@path.b, path)
        end

        private def prefixes
          # Ruby gives a file's real path for some loads and the path as
          # written for others, so a test's file can begin with either.
          @prefixes ||= [@path, File.realpath(@path)].map { |path| "#{path}/".b }
        end
      end
    end
  end
end
