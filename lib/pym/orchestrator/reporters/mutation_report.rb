# frozen_string_literal: true

require_relative "../../version"
require_relative "../metrics"
require_relative "../report_schema/project_file"
require_relative "../report_schema/translation"
require_relative "mutation_report/file_entry"
require_relative "mutation_report/test_files"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class MutationReport
        attr_reader :file_entries

        SCHEMA_VERSION = "1.0"
        private_constant(:SCHEMA_VERSION)

        def initialize(config:, poka_yokes:, results:, texts:, test_texts:)
          @config = config
          @poka_yokes = poka_yokes
          @test_files = TestFiles.new(poka_yokes, test_texts)
          by_file = results.group_by { |result| result.red_rabbit.file }
          @file_entries = by_file.map { |name, of_file| FileEntry.new(ReportSchema::ProjectFile.new(name, texts[name]), of_file) }
        end

        def file_names
          [*@file_entries.map(&:path), *@poka_yokes.filter_map(&:file)]
        end

        def poka_yoke_names
          @poka_yokes.map(&:id).zip(@poka_yokes.map(&:name)).to_h
        end

        def poka_yokes
          @poka_yokes.dup
        end

        def red_rabbits
          @file_entries.flat_map(&:red_rabbits)
        end

        def red_rabbit_count
          @file_entries.sum(&:red_rabbit_count)
        end

        def poka_yokes_completed
          @file_entries.sum(&:poka_yokes_completed)
        end

        def metrics
          Metrics.count(red_rabbits.map(&:status))
        end

        def miss_rate
          metrics.miss_rate
        end

        def mutation_score
          ReportSchema::Translation.score(miss_rate)
        end

        def to_h
          {
            schemaVersion: SCHEMA_VERSION,
            thresholds: ReportSchema::Translation.thresholds(@config),
            framework: { name: "Poka-Yoke Mutation", version: VERSION },
            files:,
            testFiles: @test_files.to_h,
          }
        end

        private def files
          @file_entries.to_h(&:pair)
        end

        # @dynamic file_entries
      end
    end
  end
end
