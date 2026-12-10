# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/processes/watch"
require_relative "reaped"
require_relative "stage"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshRun
        class Running < Stage
          def initialize(folder, child, output, timer)
            super()
            @folder = folder
            @output = output
            # A fresh process writes the start of its first poka-yoke to its results
            # file, which only a look at the folder reads.
            @watch = SharedKernel::Generic::Processes::Watch.new(child, output, timer, folder)
          end

          def outputs
            @watch.outputs
          end

          def take(ready)
            @watch.take(ready)
          end

          def wake_in
            @watch.wake_in
          end

          def done?
            @watch.done?
          end

          def reap
            Reaped.new(@folder, @watch.finish.with(errors: @output.tail))
          end

          def stop
            @watch.stop
          ensure
            @folder.remove
          end
        end
      end
    end
  end
end
