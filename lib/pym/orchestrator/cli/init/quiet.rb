# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Quiet
          def initialize(defaults)
            @defaults = defaults
          end

          def test_runner
            @defaults.test_runner.name
          end

          def reporters
            @defaults.reporters
          end
        end
      end
    end
  end
end
