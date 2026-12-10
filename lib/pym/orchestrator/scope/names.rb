# frozen_string_literal: true

require "pathname"
require_relative "../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Names
        def initialize(root)
          @root = root
          @bytes = root.b
        end

        def whole(path)
          File.absolute_path(path.b, @bytes)
        end

        def relative(path)
          # Pathname raises for a name that isn't valid UTF-8, and File.absolute_path
          # for two names with a letter outside ASCII in two encodings, so the
          # names are bytes while they are worked on.
          absolute = Pathname.new(whole(path))
          SharedKernel::Generic::ProjectPaths::FileName.of(absolute.relative_path_from(Pathname.new(@bytes)).to_s)
        end

        def glob_base(pattern)
          # Dir.glob raises when the pattern and the base, each with a letter
          # outside ASCII, are in different encodings.
          pattern.ascii_only? ? @root : @root.dup.force_encoding(pattern.encoding)
        end
      end
    end
  end
end
