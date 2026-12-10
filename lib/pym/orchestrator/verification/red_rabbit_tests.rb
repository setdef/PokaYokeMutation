# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      class RedRabbitTests < Data.define(:isolations, :slowdown)
        def run_all(runs, &)
          isolations.run_all(runs, slowdown, &)
        end

        # @dynamic isolations, slowdown
      end
    end
  end
end
