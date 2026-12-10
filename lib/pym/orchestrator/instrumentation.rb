# frozen_string_literal: true

require_relative "../shared_kernel/generic/project_paths/file_name"
require_relative "../shared_kernel/generic/unsupported_error"
require_relative "instrumentation/result"
require_relative "instrumentation/source_file"
require_relative "language_constructs/error_simulator"
require_relative "language_constructs/error_simulator/policy"
require_relative "language_constructs/instrumenter"
require_relative "scope/templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      TEMPLATES = "pym doesn't make red rabbits from ERB templates, and a scope pattern matches %<path>s. " \
        'Leave templates out with a pattern such as "%<leave_out>s".'
      private_constant(:TEMPLATES)

      def initialize(project, config, simulated_errors = LanguageConstructs::ErrorSimulator::ALL, log:)
        @root = project.root
        @policy = LanguageConstructs::ErrorSimulator::Policy.new(permitted: config.permit, log:)
        @simulated_errors = simulated_errors
        # The pool starts no worker until a file has enough to parse.
        syntax = SharedKernel::LanguageConstructs::Syntax.new(ruby_version: project.ruby.version)
        @pool = LanguageConstructs::Instrumenter::Parsing::Pool.new(config.concurrency, syntax)
      end

      def call(paths)
        template = paths.find { |path| Scope::Templates.path?(path) }
        raise(SharedKernel::Generic::UnsupportedError, message(template)) if template

        @pool.open { |pool| instrument(paths, pool) }
      end

      private def message(template)
        format(TEMPLATES, path: SharedKernel::Generic::ProjectPaths::FileName.shown(template), leave_out: Scope::Templates::LEAVE_OUT)
      end

      private def instrument(paths, pool)
        files = paths.each_with_object([]) do |path, done|
          file = SourceFile.new(@root, path, InstrumentedFile.next_id(done))
          done << file.instrumented(pool, @simulated_errors, @policy)
        end
        Result.of(files)
      end
    end
  end
end
