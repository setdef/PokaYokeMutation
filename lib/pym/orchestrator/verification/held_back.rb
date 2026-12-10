# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Verification
      class HeldBack
        attr_reader :runs

        def initialize(runs)
          @by_red_rabbit = runs.to_h { |run| [run.red_rabbit, run] }
          @runs = []
        end

        def hold?(result)
          timed_out = result.status == "Timeout"
          @runs << @by_red_rabbit[result.red_rabbit] if timed_out
          timed_out
        end

        # @dynamic runs
      end
    end
  end
end
