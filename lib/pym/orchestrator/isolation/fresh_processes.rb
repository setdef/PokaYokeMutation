# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "../../shared_kernel/generic/project_paths/listed_folder"
require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../../shared_kernel/protocol/run_messages/green_rabbit_test"
require_relative "../process_control/deferred"
require_relative "fresh_launch"
require_relative "fresh_run"
require_relative "fresh_watches"
require_relative "green_rabbit_test_verdict"
require_relative "run_folders"
require_relative "stop_on_raise"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshProcesses
        UNSTARTED = "The adapter has no options for its runs: call start first."
        private_constant(:UNSTARTED)

        def initialize(
          directory,
          root = SharedKernel::Generic::ProjectPaths::ListedFolder.of,
          launch = FreshLaunch.new(directory, root),
          folders: RunFolders.new,
          pulse: SharedKernel::Generic::Processes::Pulse.silent
        )
          @launch = launch
          @folders = folders
          @config = nil
          @running = FreshWatches.new(IO, pulse)
        end

        def start(config)
          @config = config
          nil
        end

        def run_all(runs, &)
          fly(runs, @launch) { |run, folder, slot| FreshRun.judged(run, folder, slot, &) }
        end

        def green_rabbit_test(config)
          green_rabbit_test = SharedKernel::Protocol::RunMessages::GreenRabbitTest.within(config.green_rabbit_test_timeout_minutes)
          GreenRabbitTestVerdict.awaited(green_rabbit_test) { |landing| land(green_rabbit_test, landing) }
        end

        def stop
          @running.stop
        end

        private def land(green_rabbit_test, landing)
          fly([green_rabbit_test], @launch.for_green_rabbit_test) do |run, folder, slot|
            FreshRun.new(run, folder, slot, &landing)
          end
        end

        private def fly(runs, launch, &fresh)
          config = @config or raise(SharedKernel::Protocol::RunMessages::Error, UNSTARTED)
          window = config.concurrency
          StopOnRaise.around(self) do
            # A worker whose red rabbit test ended with room for another starts the next as a
            # launch does, in the process that it has.
            @running.run(runs, window, launch.ahead(window)) do |run, slot, worker|
              held(run, slot, fresh).launch(worker || launch, config.test_runner_recipe)
            end
          end
        end

        private def held(run, slot, fresh)
          # The set holds the fresh run before signals are allowed again, so a signal that arrives
          # while its folder is made raises only once the set holds it, and stop deletes the folder.
          ProcessControl::Deferred.signals { fresh.call(run, @folders.fresh, slot).tap { |made| @running.add(made) } }
        end
      end
    end
  end
end
