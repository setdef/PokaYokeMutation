# frozen_string_literal: true

require_relative "../language_constructs/error_simulator/parsed_file"
require_relative "../language_constructs/instrumenter"
require_relative "../language_constructs/source_code/unparsable"
require_relative "instrumented_file"
require_relative "project_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class SourceFile
        def initialize(root, path)
          @file = ProjectFile.at(root, path)
        end

        def instrumented(pools, making, first_id)
          pool = pools.ruby
          read = @file.read
          made = making.made(parsed(read, pool.syntax), first_id)
          instrumenter = LanguageConstructs::Instrumenter.new(read.text, pool)
          InstrumentedFile.of(read, made, instrumenter.instrument(made.red_rabbits))
        end

        private def parsed(read, syntax)
          parsed = syntax.parse(read.text)
          name = @file.name
          return LanguageConstructs::ErrorSimulator::ParsedFile.of(name, parsed) if parsed.success?

          raise(LanguageConstructs::SourceCode::Unparsable.unparsable(name, parsed.errors.first, syntax.ruby_version))
        end
      end
    end
  end
end
