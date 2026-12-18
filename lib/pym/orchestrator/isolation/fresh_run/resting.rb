# frozen_string_literal: true

require_relative "ahead"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Resting < Ahead
          def initialize(folder, worker, line, &replacement)
            super(folder, worker, line)
            @replacement = replacement
          end

          def release(run)
            # A worker can end while the red rabbit test waits, as when a thread that an earlier
            # red rabbit test started ends the process, and the test would then get a
            # RuntimeError that it didn't earn. So a worker that ended gives way to another, as a
            # waiting worker of the fork parent does.
            return super if worker.running?

            worker.stop
            @replacement.call.release(run)
          end
        end
      end
    end
  end
end
