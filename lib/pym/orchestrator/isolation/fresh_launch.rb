# frozen_string_literal: true

require "rbconfig"
require_relative "../../shared_kernel/generic/processes/timer"
require_relative "fresh_run/running"
require_relative "fresh_spawn"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshLaunch
        def initialize(directory, root, process = Process, ruby: RbConfig.ruby)
          @spawn = FreshSpawn.new("fresh", directory, root, process, ruby:)
        end

        def ahead(_window)
          0
        end

        def for_green_rabbit_test
          self
        end

        def call(folder, slotted, recipe)
          run = slotted.run
          words = [*recipe.words, *folder.paths(run)]
          child, output = started(folder, slotted, words)
          FreshRun::Running.new(folder, child, output, SharedKernel::Generic::Processes::Timer.new(run.timeout_ms))
        end

        private def started(folder, slotted, words)
          # The red rabbit is active before the process starts, so its switch
          # takes the red rabbit's branch while its file loads.
          environment = slotted.environment
          folder.started { |streams| @spawn.call(environment, words, streams) }
        end
      end
    end
  end
end
