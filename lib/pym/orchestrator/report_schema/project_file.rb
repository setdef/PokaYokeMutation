# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/file_name"
require_relative "../source_text/text"

module PokaYokeMutation
  module Orchestrator
    module ReportSchema
      class ProjectFile
        attr_reader :name

        def initialize(name, text)
          @name = name
          @text = text
        end

        def display_name
          SharedKernel::Generic::ProjectPaths::FileName.shown(@name)
        end

        def language
          File.extname(@name).casecmp?(".erb") ? "erb" : "ruby"
        end

        def source
          @text.scrub
        end

        def location(start_offset, end_offset)
          (@source_text ||= SourceText::Text.new(@text)).location(start_offset, end_offset)
        end

        # @dynamic name
      end
    end
  end
end
