# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/plain_failure"
require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module SourceCode
        class Unparsable < SharedKernel::Generic::PlainFailure
          def self.unparsable(path, error, ruby_version)
            new(
              "pym can't parse #{SharedKernel::Generic::ProjectPaths::FileName.shown(path)} " \
                "as Ruby #{ruby_version}: #{error.message}, " \
                "on line #{error.location.start_line}. Fix the file, or leave it out of scope with a pattern that " \
                "starts with \"!\"."
            )
          end
        end
      end
    end
  end
end
