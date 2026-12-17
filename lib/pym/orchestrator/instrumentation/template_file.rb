# frozen_string_literal: true

require_relative "../language_constructs/instrumenter/template/source"
require_relative "parsed_template"
require_relative "project_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class TemplateFile
        def initialize(root, path, parser)
          @file = ProjectFile.at(root, path)
          @parser = parser
        end

        def instrumented(pools, making, first_id)
          read = @file.read
          text = read.text
          source = LanguageConstructs::Instrumenter::Template::Source.of(text, @parser.call(text))
          ParsedTemplate.new(@file.name, source, pools.template).instrumented(read, making, first_id)
        end
      end
    end
  end
end
