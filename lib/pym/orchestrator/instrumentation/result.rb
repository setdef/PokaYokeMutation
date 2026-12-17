# frozen_string_literal: true

require_relative "../events/plan_ready"
require_relative "../events/sources_read"
require_relative "cached_files"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class Result < Data.define(:cached, :texts, :paths, :red_rabbits, :unrun)
        def self.of(files)
          new(
            cached: CachedFiles.of(files),
            texts: files.to_h(&:text_entry),
            paths: files.to_h { |file| [file.name, file.path] },
            red_rabbits: files.flat_map(&:red_rabbits),
            unrun: files.flat_map(&:unrun)
          )
        end

        def read
          Events::SourcesRead.new(texts:)
        end

        def every_red_rabbit
          [*red_rabbits, *unrun.map(&:red_rabbit)].sort_by(&:id)
        end

        def keeping(&)
          with(red_rabbits: red_rabbits.select(&), unrun: unrun.select { |result| yield(result.red_rabbit) })
        end

        def planned(plan)
          ready = plan.call(red_rabbits, paths)
          Events::PlanReady.new(runs: ready.runs, unrun: unrun + ready.unrun)
        end

        # @dynamic cached, texts, paths, red_rabbits, unrun
      end
    end
  end
end
