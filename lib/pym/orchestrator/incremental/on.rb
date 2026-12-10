# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class On
        def initialize(store, config, log, evidence)
          @store = store
          @config = config
          @log = log
          @evidence = evidence
        end

        def recall(runs, observed)
          # Checked first, as the json reporter checks its file, so that pym can store the result of
          # every red rabbit that it runs through the poka-yokes.
          @store.keep_inside
          recall = recalled(runs, observed)
          @log.puts(recall.line)
          recall
        end

        private def recalled(runs, observed)
          evidence = @evidence.call(observed)
          return @store.forced(evidence, observed.texts.keys) if @config.force

          @store.recall(runs, evidence)
        end
      end
    end
  end
end
