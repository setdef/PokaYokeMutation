# frozen_string_literal: true

require_relative "../events"
require_relative "../project_output/output_file"
require_relative "json_names"
require_relative "whole_run"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class ReportFile < WholeRun
        def initialize(config:, root:, name:, file_name:, format:)
          super(config:, root:)
          @json_names = JsonNames.new(name)
          @format = format
          output_file = ProjectOutput::OutputFile
          @file = output_file.new(output_file::Writer.reporter(name), root, file_name)
        end

        def call(event)
          refuse_before_any_red_rabbit_runs(event) if event.is_a?(Events::GreenRabbitTestCompleted)
          super
        end

        private def refuse_before_any_red_rabbit_runs(event)
          @json_names.refuse_in(event.result.results)
          @file.keep_inside
        end

        private def quoting_test_files?
          true
        end

        private def publish(report)
          # The content is made before the file is touched, so that a system error while it is made
          # isn't reported as a failure to write.
          @file.write(@format.call(report))
        end
      end
    end
  end
end
