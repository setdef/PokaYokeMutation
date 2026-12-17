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
          result = @result
          return UnparsableTemplate.new(@name, result, @pool.syntax).file(read, making.log) if result.failure?

          made = making.made(parsed(result), first_id)
          splicing = LanguageConstructs::Instrumenter::Template::Splicing.new(@source, @pool)
          InstrumentedFile.of(read, made, splicing.instrument(made.red_rabbits))
        end

        private def parsed(result)
          LanguageConstructs::ErrorSimulator::ParsedFile.new(path: @name, result:, comments: @source.comments(result))
        end
      end
    end
  end
end
