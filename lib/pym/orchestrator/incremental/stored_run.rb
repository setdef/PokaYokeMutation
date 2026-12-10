# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/json_value"
require_relative "evidence"
require_relative "matching"
require_relative "partial"
require_relative "reused"
require_relative "standing"
require_relative "stored_result"
require_relative "stored_time"
require_relative "unusable"

module PokaYokeMutation
  module Orchestrator
    module Incremental
      class StoredRun < Data.define(:pym, :stored_at, :evidence, :results)
        include SharedKernel::Protocol::JsonValue

        CHANGED = "%<what>s changed since the verification of %<when>s"
        POKA_YOKES_CHANGED = "only files of poka-yokes changed since the verification of %<when>s, so the red " \
          "rabbits that run through your poka-yokes are those that the changed poka-yokes reach, the static ones, " \
          "and any without a stored result"
        UNSTORED = "none of the files, options, or Ruby that the stored results rest on has changed since the " \
          "verification of %<when>s, but the file doesn't hold results for these red rabbits"
        private_constant(:CHANGED, :POKA_YOKES_CHANGED, :UNSTORED)

        def self.readers
          {
            stored_at: StoredTime.method(:read).to_proc,
            evidence: Evidence.method(:from_h).to_proc,
            results: method(:read_results).to_proc,
          }
        end

        def self.read_results(values)
          values.map { |value| StoredResult.from_h(value) }
        end

        def recall(runs, now, store)
          unchanged_since(now)
          poka_yokes = now.poka_yokes_since(evidence)
          return resumed(runs, now, store) if poka_yokes.none?

          Partial.new(store, now, Standing.new(results, poka_yokes, runs), shown_at, POKA_YOKES_CHANGED)
        end

        def shown_at
          StoredTime.shown(stored_at)
        end

        def without(files)
          with(results: results.reject { |stored| stored.of?(files) })
        end

        private def resumed(runs, now, store)
          matching = Matching.new(results, runs)
          return Reused.new(matching.kept, shown_at) if matching.rest.empty?

          Partial.new(store, now, matching, shown_at, UNSTORED)
        end

        private def unchanged_since(now)
          change = now.change_since(evidence)
          raise(Unusable, format(CHANGED, what: change, when: shown_at)) if change
        end

        # @dynamic pym, stored_at, evidence, results
      end
    end
  end
end
