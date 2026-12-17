# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "instrumented_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class UnparsableTemplate
        WARNING = "Warning: pym doesn't make red rabbits from %<path>s, because it can't parse the Ruby in the " \
          "template's tags as Ruby %<ruby_version>s: %<error>s, on line %<line>s."
        private_constant(:WARNING)

        def initialize(name, result, syntax)
          @name = name
          @error = result.errors.first
          @syntax = syntax
        end

        def file(read, log)
          log.warn(warning)
          InstrumentedFile.unchanged(read)
        end

        private def warning
          path = SharedKernel::Generic::ProjectPaths::FileName.shown(@name)
          error = @error
          format(
            WARNING,
            path:,
            ruby_version: @syntax.ruby_version,
            error: error.message,
            line: error.location.start_line
          )
        end
      end
    end
  end
end
