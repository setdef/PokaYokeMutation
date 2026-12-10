# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    class Plan
      class BeforeHook
        def initialize(files)
          # The green rabbit test gives each path as bytes, and the instrumentation names each file
          # with FileName.of, so a path matches only once it is named the same way.
          @files = files.to_set { |path| SharedKernel::Generic::ProjectPaths::FileName.of(path) }
        end

        def split(red_rabbits, paths)
          red_rabbits.partition { |red_rabbit| @files.include?(paths[red_rabbit.file]) }
        end
      end
    end
  end
end
