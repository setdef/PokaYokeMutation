# frozen_string_literal: true

require_relative "line"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Logged
          INTERVAL_SECONDS = 10
          private_constant(:INTERVAL_SECONDS)

          def initialize(io, ink)
            @io = io
            @ink = ink
            @last = 0
          end

          def update(tally, elapsed)
            return if elapsed - @last < INTERVAL_SECONDS

            @io.write("#{Line.new(tally, elapsed:, ink: @ink).plain}\n")
            @last = elapsed
          end

          def tick(tally, elapsed)
            update(tally, elapsed)
          end

          def finish
            nil
          end
        end
      end
    end
  end
end
