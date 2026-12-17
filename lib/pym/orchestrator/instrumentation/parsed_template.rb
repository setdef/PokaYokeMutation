# frozen_string_literal: true

require_relative "../language_constructs/error_simulator/parsed_file"
require_relative "../language_constructs/instrumenter/template/splicing"
require_relative "instrumented_file"
require_relative "unparsable_template"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class ParsedTemplate
        def initialize(name, source, pool)
          @name = name
          @source = source
          @pool = pool
          @result = pool.syntax.parse(source.ruby)
        end

        def instrumented(read, making, first_id)
          fault = failure
          return UnparsableTemplate.new(@name, fault).file(read, making.log) if fault

          made = making.made(parsed, first_id)
          splicing = LanguageConstructs::Instrumenter::Template::Splicing.new(@source, @pool)
          InstrumentedFile.of(read, made, splicing.instrument(made.red_rabbits))
        end

        private def failure
          result = @result
          @source.fault || (UnparsableTemplate.fault(result, @pool.syntax) if result.failure?)
        end

        private def parsed
          result = @result
          LanguageConstructs::ErrorSimulator::ParsedFile.new(path: @name, result:, comments: @source.comments(result))
        end
      end
    end
  end
end
