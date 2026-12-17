# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../language_constructs/instrumenter/template/tags"
require_relative "instrumented_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class UnparsableTemplate
        WARNING = "Warning: pym doesn't make red rabbits from %<path>s, because %<reason>s, on line %<line>s."
        RUBY = "it can't parse the Ruby in the template's tags as Ruby %<ruby_version>s: %<error>s"
        private_constant(:RUBY, :WARNING)

        def self.fault(result, syntax)
          error = result.errors.first
          reason = format(RUBY, ruby_version: syntax.ruby_version, error: error.message)
          LanguageConstructs::Instrumenter::Template::Tags::Fault.new(reason:, line: error.location.start_line)
        end

        def initialize(name, fault)
          @name = name
          @fault = fault
        end

        def file(read, log)
          fault = @fault
          path = SharedKernel::Generic::ProjectPaths::FileName.shown(@name)
          log.warn(format(WARNING, path:, reason: fault.reason, line: fault.line))
          InstrumentedFile.unchanged(read)
        end
      end
    end
  end
end
