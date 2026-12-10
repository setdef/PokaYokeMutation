# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module JsonFileNames
        def self.refuse(names, text, reporter)
          file_name = SharedKernel::Generic::ProjectPaths::FileName
          name = names.find { |each| !file_name.utf8?(each) }
          return unless name

          raise(SharedKernel::Generic::UnsupportedError, format(text, reporter:, name: file_name.shown(name)))
        end
      end
    end
  end
end
