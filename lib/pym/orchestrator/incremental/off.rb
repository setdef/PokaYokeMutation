# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Incremental
      module Off
        def self.recall(_runs, _observed)
          self
        end

        def self.reused
          []
        end

        def self.run_all(runs, red_rabbit_tests, &)
          red_rabbit_tests.run_all(runs, &)
        end
      end
    end
  end
end
