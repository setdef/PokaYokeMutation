# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/processes/timer"
require_relative "running"
require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Ahead < Stage
          def initialize(folder, child, output, release)
            super()
            @folder = folder
            @child = child
            @output = output
            @release = release
          end

          def outputs
            @output.outputs
          end

          def take(ready)
            # What the process writes while it loads is copied, so it never blocks on a full pipe.
            # Whether it has ended is checked only once it is released.
            @output.take(ready) { nil }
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
            @release.release
            # The limit for starting counts from here, because until now the
            # process had no red rabbit test to start.
            Running.new(@folder, @child, @output, SharedKernel::Generic::Processes::Timer.new(run.timeout_ms))
          end

          def stop
            @release.close
            @child.stop
          ensure
            @output.close
            @folder.remove
          end
        end
      end
    end
  end
end
