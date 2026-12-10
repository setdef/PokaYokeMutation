# frozen_string_literal: true

require_relative "stored_text"
require_relative "unusable"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class StoredRuns
        NONE = "no results are stored there yet"
        NOT_A_FILE = "the path isn't a file"
        private_constant(:NONE, :NOT_A_FILE)

        def self.at(path)
          raise(Unusable, NONE) unless File.exist?(path)
          raise(Unusable, NOT_A_FILE) unless File.file?(path)

          new(StoredText.parse(StoredText.reading { File.read(path, encoding: Encoding::UTF_8) }))
        end

        def self.found_at(path)
          at(path)
        rescue Unusable
          new([])
        end

        def initialize(runs)
          @runs = runs
        end

        def of_options(evidence)
          @runs.find { |run| evidence.same_options?(run.evidence) } || @runs.first
        end

        def beside(now, files)
          StoredRuns.new(now.nearby(@runs).map { |run| run.without(files) }).holding_results
        end

        def holding_results
          @runs.select { |run| run.results.any? }
        end
      end
    end
  end
end
