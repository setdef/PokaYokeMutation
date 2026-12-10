# frozen_string_literal: true

require "English"
require_relative "../../version"
require_relative "../cleanup/limit"
require_relative "../project_output/output_file"
require_relative "rerun"
require_relative "stopped"
require_relative "stored_result"
require_relative "stored_run"
require_relative "stored_runs"
require_relative "unusable"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class Store
        FILE_NAME = File.join("reports", "pym-incremental.json")
        WRITER = ProjectOutput::OutputFile::Writer.new(name: "pym", again: "it", remedy: "set incremental to false")
        FORCED = "force is true"
        public_constant(:FILE_NAME)
        private_constant(:WRITER, :FORCED)

        def initialize(root, log, clock = -> { Time.now }, limit = Cleanup::Limit::SYSTEM)
          @file = ProjectOutput::OutputFile.new(WRITER, root, FILE_NAME)
          @clock = clock
          @stopped = Stopped.new(self, log, limit)
          @others = []
        end

        def keep_inside
          @file.keep_inside
        end

        def check
          @file.check
        end

        def recall(runs, evidence)
          @others = []
          stored = StoredRuns.at(@file.path)
          @others = stored.beside(evidence, [])
          stored.of_options(evidence).recall(runs, evidence, self)
        rescue Unusable
          Rerun.new(self, evidence, $ERROR_INFO.to_s)
        end

        def forced(evidence, files)
          # With force, the stored results of these files' red rabbits go from every stored
          # verification of other options too.
          @others = StoredRuns.found_at(@file.path).beside(evidence, files.map(&:b))
          Rerun.new(self, evidence, FORCED)
        end

        def write(evidence, results, kept = [])
          stored_at = @clock.call.utc.iso8601
          stored = kept + results.map { |result| StoredResult.new(stored_at:, result:) }
          run = StoredRun.new(pym: VERSION, stored_at:, evidence:, results: stored)
          @file.replace(JSON.generate(run.as_json.merge(StoredText::OTHERS => @others.map(&:as_json))))
        end

        def keep(evidence, results, kept)
          @stopped.keep(evidence, results, kept)
        end
      end
    end
  end
end
