# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class TestSources
        def initialize(root, boundary: SharedKernel::Generic::ProjectPaths::Boundary.new(root))
          # As bytes, because a name that isn't valid UTF-8 and a root with a letter outside ASCII
          # make File.expand_path raise otherwise. The root is made absolute first, because an empty
          # or relative root is the working directory, whose path has an encoding of its own.
          @root = File.expand_path(root).b
          @boundary = boundary
        end

        def read(poka_yokes)
          poka_yokes.each_with_object(Hash(nil)) do |poka_yoke, texts|
            name = poka_yoke.file
            texts[name] = text(name) if name && !texts.key?(name) && inside?(name)
          end
        end

        private def inside?(name)
          @boundary.contains?(name)
        # A Minitest test that class_eval defines from a string has "(eval at
        # ...)" for its file, which doesn't exist, and which Windows refuses as
        # a path with EINVAL. Such a file has no text, as one outside the root.
        rescue Errno::ENOENT, Errno::EINVAL
          false
        end

        private def text(name)
          File.binread(File.expand_path(name.b, @root)).force_encoding(Encoding::UTF_8)
        end
      end
    end
  end
end
