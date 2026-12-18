# frozen_string_literal: true

require_relative "ahead_process"
require_relative "ahead_worker"
require_relative "fresh_launch"
require_relative "fresh_run/ahead"
require_relative "fresh_spawn"
require_relative "program"
require_relative "worker_limits"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class AheadLaunch
        FIRST = ""
        private_constant(:FIRST)

        def initialize(
          directory,
          root,
          host = SharedKernel::Generic::Processes::Host.running,
          limits = WorkerLimits.new,
          program: Program.running
        )
          @spawn = FreshSpawn.new("ahead", directory, root, host, program:)
          @green_rabbit_test = FreshLaunch.new(directory, root, host, program:, reuse: limits.reuse)
          @limits = limits
        end

        def ahead(window)
          @limits.ahead(window)
        end

        def for_green_rabbit_test
          # Nothing else runs through the poka-yokes during the green rabbit
          # test, so its process has nothing to load beside.
          @green_rabbit_test
        end

        def call(folder, slotted, recipe)
          run_path, results_path, = folder.paths(AheadWorker.runtime(slotted.run))
          words = [*recipe.words, run_path, results_path]
          worker = homed(folder.another) { |home| started(home, slotted, [*words, home.groups_path]) }
          # The first release releases the red rabbit test that the command line holds.
          FreshRun::Ahead.new(folder, worker, FIRST)
        end

        private def homed(home)
          yield(home)
        rescue
          home.remove
          raise
        end

        private def started(home, slotted, words)
          # No red rabbit is active while the project loads: the worker makes each red rabbit active
          # once its red rabbit test is released. As in every fresh process, its slot is its own
          # from the start, and stays its own for each red rabbit test it runs.
          # @type var command: [Hash[String, String?], Array[String]]
          command = [slotted.environment(nil), words]
          process = AheadProcess.opened(home) { |output| @spawn.gated(home, command, output) }
          AheadWorker.new(process, slot: slotted.slot, room: @limits.room, launch: self)
        end
      end
    end
  end
end
