# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      class Progress
        class Stopwatch
          def initialize(clock)
            @clock = clock
            @started = clock.call
          end

          def restart
            @started = @clock.call
          end

          def elapsed
            @clock.call - @started
          end
        end
      end
    end
  end
end
