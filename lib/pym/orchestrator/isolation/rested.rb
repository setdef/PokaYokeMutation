# frozen_string_literal: true

require_relative "../../shared_kernel/generic/cleanup_steps"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Rested
        def initialize(workers)
          @workers = workers
        end

        def take_up(waiting)
          # A worker with room for another red rabbit test takes the next at once, and one with
          # nothing left to take ends, so that none waits past the batch and holds its slot.
          until @workers.empty?
            worker = @workers.first
            waiting.empty? ? worker.stop : yield(waiting.shift, worker.slot, worker)
            @workers.shift
          end
        ensure
          SharedKernel::Generic::CleanupSteps.stop_all(@workers)
        end
      end
    end
  end
end
