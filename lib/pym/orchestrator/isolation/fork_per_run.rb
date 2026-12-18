# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "../../shared_kernel/generic/project_paths/listed_folder"
require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../../shared_kernel/protocol/run_messages/green_rabbit_test"
require_relative "../process_control/deferred"
require_relative "flight"
require_relative "flights"
require_relative "forkable_runs"
require_relative "green_rabbit_test_verdict"
require_relative "parent_launch"
require_relative "stop_on_raise"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ForkPerRun
        UNSTARTED = "The fork parent isn't running: call start first."
        LOST_STATUS = "The green rabbit test's process ended, but the process that forked it can't learn how a " \
          "process that it forked ended, so pym can't tell what your poka-yokes did. Code that the poka-yokes " \
          "load ignores SIGCHLD or reaps child " \
          "processes itself, as `trap(\"CHLD\", \"IGNORE\")` or a thread that calls `Process.wait` does. " \
          "Remove it from the code that the poka-yokes load: don't ignore SIGCHLD, and don't reap child processes."
        private_constant(:UNSTARTED, :LOST_STATUS)

        def initialize(
          directory,
          root = SharedKernel::Generic::ProjectPaths::ListedFolder.of,
          launch = ParentLaunch.new(directory, root),
          advice:,
          pulse: SharedKernel::Generic::Processes::Pulse.silent
        )
          @advice = advice
          @pulse = pulse
          @launch = launch
          @flights = nil
        end

        def start(config)
          StopOnRaise.around(self) do
            # Signals wait until the adapter holds the parent it launched, so that stop reaches the
            # parent however the start ends.
            parent = ProcessControl::Deferred.signals { held(config) }
            parent.await_ready(advice: @advice.slow_load_advice(config.test_runner))
          end
        end

        def run_all(runs, &)
          fly(ForkableRuns.new(runs).checked.map { |run| Flight.judged(run, &) })
        end

        def green_rabbit_test(config)
          green_rabbit_test = SharedKernel::Protocol::RunMessages::GreenRabbitTest.within(config.green_rabbit_test_timeout_minutes)
          GreenRabbitTestVerdict.awaited(green_rabbit_test, lost_status: LOST_STATUS) do |landing|
            fly([Flight.new(green_rabbit_test, &landing)])
          end
        end

        def stop
          # A signal that arrives during the stop waits until the parent and its group are killed,
          # or a parent stuck loading the poka-yokes would run forever. Only the wait for the parent
          # to end, in ParentEnd, takes a signal at once.
          ProcessControl::Deferred.signals do
            flights = @flights
            @flights = nil
            flights&.stop
          end
        end

        private def held(config)
          parent = @launch.call(config.test_runner_recipe, config.max_test_runner_reuse)
          @flights = Flights.new(parent, config.concurrency, @pulse)
          parent
        end

        private def fly(list)
          flights = @flights or raise(SharedKernel::Protocol::RunMessages::Error, UNSTARTED)
          StopOnRaise.around(self) { flights.run(list) }
        end
      end
    end
  end
end
