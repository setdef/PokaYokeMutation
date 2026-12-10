# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../language_constructs/error_simulator/parsed_file"
require_relative "../language_constructs/error_simulator/walk"
require_relative "../language_constructs/instrumenter"
require_relative "../language_constructs/source_code/unparsable"
require_relative "instrumented_file"
require_relative "read_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class SourceFile
        def initialize(root, path, first_id)
          @path = path
          @first_id = first_id
          # As bytes, because a name that isn't valid UTF-8 and a root with a
          # letter outside ASCII make File.absolute_path raise otherwise.
          absolute = File.absolute_path(path.b, File.absolute_path(root).b)
          @absolute = SharedKernel::Generic::ProjectPaths::FileName.of(absolute)
        end

        def instrumented(pool, simulated_errors, policy)
          source = File.binread(@absolute).force_encoding(Encoding::UTF_8)
          made = made_from(parsed(source, pool.syntax), simulated_errors, policy)
          instrumented = LanguageConstructs::Instrumenter.new(source, pool).instrument(made.red_rabbits)
          InstrumentedFile.of(ReadFile.new(path: @absolute, name: @path, text: source), made, instrumented)
        end

        private def parsed(source, syntax)
          parsed = syntax.parse(source)
          return parsed if parsed.success?

          raise(LanguageConstructs::SourceCode::Unparsable.unparsable(@path, parsed.errors.first, syntax.ruby_version))
        end

        private def made_from(result, simulated_errors, policy)
          LanguageConstructs::ErrorSimulator::Walk.new(
            LanguageConstructs::ErrorSimulator::ParsedFile.of(@path, result),
            simulated_errors:,
            first_id: @first_id,
            policy:
          ).made
        end
      end
    end
  end
end
