# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/processes/timer"
require_relative "stage"
require_relative "working"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Ahead < Stage
          def initialize(folder, worker, line)
            super()
            @folder = folder
            @worker = worker
            @line = line
          end

          def outputs
            @worker.outputs
          end

          def take(ready)
            # What the process writes while it waits is read, so it never blocks on a full pipe.
            @worker.wait(ready)
          end

          def wake_in
            nil
          end

          def done?
            false
          end

          def ahead?
            true
          end

          def release(run)
            @worker.release(@line)
            # The limit for starting counts from here, because until now the
            # process had no red rabbit test to start.
            Working.new(@folder, @worker, SharedKernel::Generic::Processes::Timer.new(run.timeout_ms))
          end

          def stop
            @worker.stop
          ensure
            @folder.remove
          end

          private attr_reader(:worker)

          # @dynamic worker
        end
      end
    end
  end
end
