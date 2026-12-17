# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "read_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class ProjectFile < Data.define(:name, :absolute)
        def self.at(root, name)
          # As bytes, because a name that isn't valid UTF-8 and a root with a
          # letter outside ASCII make File.absolute_path raise otherwise.
          absolute = File.absolute_path(name.b, File.absolute_path(root).b)
          new(name:, absolute: SharedKernel::Generic::ProjectPaths::FileName.of(absolute))
        end

        def read
          ReadFile.new(path: absolute, name:, text: File.binread(absolute).force_encoding(Encoding::UTF_8))
        end

        # @dynamic name, absolute
      end
    end
  end
end
