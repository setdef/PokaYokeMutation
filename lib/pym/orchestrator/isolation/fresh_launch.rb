# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/timer"
require_relative "fresh_run/running"
require_relative "fresh_spawn"
require_relative "program"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshLaunch
        def initialize(
          directory,
          root,
          host = SharedKernel::Generic::Processes::Host.running,
          program: Program.running,
          reuse: nil
        )
          @spawn = FreshSpawn.new("fresh", directory, root, host, program:)
          # The green rabbit test counts its hits when the workers beside it may run more than one
          # red rabbit test, as it learns from the limit, the last word on its command line.
          @details = reuse ? [reuse.to_s] : []
        end

        def ahead(_window)
          0
        end

        def for_green_rabbit_test
          self
        end

        def call(folder, slotted, recipe)
          run = slotted.run
          words = [*recipe.words, *folder.paths(run), *@details]
          child, output = started(folder, slotted, words)
          FreshRun::Running.new(folder, child, output, SharedKernel::Generic::Processes::Timer.new(run.timeout_ms))
        end

        private def started(folder, slotted, words)
          # The red rabbit is active before the process starts, so its switch
          # takes the red rabbit's branch while its file loads.
          started, gate = @spawn.gated(folder, [slotted.environment, words])
          # The process waits for the line before it loads the project's code,
          # and the spawn has put it in its group by now.
          gate.release
          started
        end
      end
    end
  end
end
