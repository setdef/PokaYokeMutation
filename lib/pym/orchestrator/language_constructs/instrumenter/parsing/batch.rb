# frozen_string_literal: true

require_relative "limit"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class Batch
            def initialize(source, shares, workers, syntax)
              @source = source
              @seconds = Limit.seconds(source, syntax)
              @asked = workers.zip(shares).filter_map { |worker, share| [worker, share] if share }
            end

            def run
              @asked.each do |worker, share|
                worker.give(@source, @seconds)
                worker.ask(share)
              end
              @asked.flat_map { |worker, share| worker.verdicts(share) }
            end
          end
        end
      end
    end
  end
end
