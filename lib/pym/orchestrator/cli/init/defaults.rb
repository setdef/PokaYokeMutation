# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Defaults < Data.define(:test_runner, :reporters)
          # @dynamic test_runner, reporters
        end
      end
    end
  end
end
