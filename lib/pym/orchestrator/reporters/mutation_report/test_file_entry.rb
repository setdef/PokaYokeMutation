# frozen_string_literal: true

require_relative "../../report_schema/project_file"
require_relative "poka_yoke_entry"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        class TestFileEntry
          def initialize(name, poka_yokes, text)
            @name = name
            @poka_yokes = poka_yokes
            @text = text
          end

          def to_h
            { tests: @poka_yokes.map { |poka_yoke| PokaYokeEntry.new(poka_yoke).to_h }, **source }
          end

          private def source
            name = @name
            name ? { source: ReportSchema::ProjectFile.new(name, @text.to_s).source } : {}
          end
        end
      end
    end
  end
end
