# frozen_string_literal: true

require_relative "test_file_entry"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        class TestFiles
          def initialize(poka_yokes, texts)
            @poka_yokes = poka_yokes
            @texts = texts
          end

          def to_h
            by_file = @poka_yokes.group_by { |poka_yoke| inside(poka_yoke.file) }
            by_file.to_h { |name, poka_yokes| [name.to_s, TestFileEntry.new(name, poka_yokes, @texts[name]).to_h] }
          end

          private def inside(file)
            file if file && @texts.key?(file)
          end
        end
      end
    end
  end
end
