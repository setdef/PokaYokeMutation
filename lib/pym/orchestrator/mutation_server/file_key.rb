# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../../shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      module FileKey
        NOT_UTF8 = "pym serve can't give the file \"%<name>s\", because JSON holds only UTF-8 text and " \
          "the file's name isn't. Leave the file out of scope."
        private_constant(:NOT_UTF8)

        def self.of(name)
          file_name = SharedKernel::Generic::ProjectPaths::FileName
          return file_name.of(name) if file_name.utf8?(name)

          raise(SharedKernel::Generic::UnsupportedError, format(NOT_UTF8, name: file_name.shown(name)))
        end
      end
    end
  end
end
