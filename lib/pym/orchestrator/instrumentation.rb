# frozen_string_literal: true

require_relative "../shared_kernel/language_constructs/syntax"
require_relative "instrumentation/herb_templates"
require_relative "instrumentation/instrumented_file"
require_relative "instrumentation/making"
require_relative "instrumentation/pools"
require_relative "instrumentation/result"
require_relative "instrumentation/source_file"
require_relative "instrumentation/template_refusal"
require_relative "language_constructs/error_simulator"
require_relative "language_constructs/error_simulator/policy"
require_relative "scope/templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      TEMPLATES = { true => TemplateRefusal, false => HerbTemplates }.freeze
      public_constant(:TEMPLATES)

      def initialize(
        project,
        config,
        simulated_errors = LanguageConstructs::ErrorSimulator::ALL,
        log:,
        templates: TEMPLATES[Gem.win_platform?].new
      )
        @root = project.root
        policy = LanguageConstructs::ErrorSimulator::Policy.new(permitted: config.permit, log:)
        @making = Making.new(simulated_errors:, policy:)
        @templates = templates
        syntax = SharedKernel::LanguageConstructs::Syntax.new(ruby_version: project.ruby.version)
        @pools = Pools.new(config.concurrency, syntax)
      end

      def call(paths)
        # Every file is known before any is read, so a file that can't be
        # instrumented stops the verification before the others cost anything.
        files = paths.map { |path| file(path) }
        @pools.open { |pools| instrument(files, pools) }
      end

      private def file(path)
        Scope::Templates.path?(path) ? @templates.file(@root, path) : SourceFile.new(@root, path)
      end

      private def instrument(files, pools)
        Result.of(
          files.each_with_object([]) do |file, done|
            done << file.instrumented(pools, @making, InstrumentedFile.next_id(done))
          end
        )
      end
    end
  end
end
