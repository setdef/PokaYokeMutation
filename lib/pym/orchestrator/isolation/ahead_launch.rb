# frozen_string_literal: true

require "etc"
require "rbconfig"
require_relative "../../shared_kernel/verification/red_rabbit_test"
require_relative "fresh_launch"
require_relative "fresh_run/ahead"
require_relative "fresh_spawn"
require_relative "program"
require_relative "release_pipe"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class AheadLaunch
        STATIC = "Red rabbit %<id>p is static, so pym runs it through the poka-yokes in a fresh process that starts " \
          "with the red rabbit active. A process that starts ahead loads your code with no red rabbit active."
        private_constant(:STATIC)

        def initialize(
          directory,
          root,
          host = SharedKernel::Generic::Processes::Host.running,
          processors = Etc.nprocessors,
          program: Program.running
        )
          @spawn = FreshSpawn.new("ahead", directory, root, host, program:)
          @green_rabbit_test = FreshLaunch.new(directory, root, host, program:)
          @processors = processors
        end

        def ahead(window)
          # Once the red rabbit tests keep every processor busy, a process that
          # loads beside them slows them down by more than it saves. On Windows,
          # with Ruby 4.0.10 and 216 runtime red rabbits, processes started ahead
          # halved the verification at a concurrency of 1, gained nothing from 8
          # red rabbit tests at once, and, at the default concurrency, a process
          # ahead for every red rabbit test made it 6% slower.
          (@processors - window).clamp(0, window)
        end

        def for_green_rabbit_test
          # Nothing else runs through the poka-yokes during the green rabbit
          # test, so its process has nothing to load beside.
          @green_rabbit_test
        end

        def call(folder, slotted, recipe)
          run = slotted.run
          if run.is_a?(SharedKernel::Verification::RedRabbitTest) && run.static
            raise(ArgumentError, format(STATIC, id: run.red_rabbit_id))
          end

          launched(folder, slotted, [*recipe.words, *folder.paths(run)])
        end

        private def launched(folder, slotted, words)
          # No red rabbit is active while the project loads: the process makes its red rabbit active
          # once its red rabbit test is released. As in every fresh process, its slot is its own from the
          # start.
          # @type var command: [Hash[String, String?], Array[String]]
          command = [slotted.environment(nil), words]
          (child, output), release = ReleasePipe.opened { |input| started(folder, command, input) }
          FreshRun::Ahead.new(folder, child, output, release)
        end

        private def started(folder, command, input)
          environment, words = command
          folder.started(input) { |streams| @spawn.call(environment, words, streams) }
        end
      end
    end
  end
end
