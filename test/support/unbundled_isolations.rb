# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require "delegate"
require "pym/orchestrator/isolation/ahead_launch"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/fresh_processes"
require "pym/orchestrator/test_runner_advice"
require "pym/shared_kernel/generic/processes/host"
require "pym/shared_kernel/generic/processes/pulse"

module PokaYokeMutation
  # The isolation adapters, with real launches that start their processes
  # without the bundle's setup (see LockedGems).
  module ::UnbundledIsolations
    SILENT = SharedKernel::Generic::Processes::Pulse.silent
    private_constant(:SILENT)

    # Process, except that each process it spawns starts without the bundle's
    # setup.
    class UnbundledProcess < SimpleDelegator
      def initialize
        super(Process)
      end

      def spawn(*command)
        __getobj__.spawn(*LockedGems.unbundled(command))
      end
    end

    HOST = SharedKernel::Generic::Processes::Host.with(UnbundledProcess.new)
    private_constant(:HOST)

    def self.fresh(cache, root, pulse = SILENT)
      launch = Orchestrator::Isolation::FreshLaunch.new(cache, root, HOST)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch, pulse:)
    end

    def self.ahead(cache, root, pulse = SILENT, limits: Orchestrator::Isolation::WorkerLimits.new)
      launch = Orchestrator::Isolation::AheadLaunch.new(cache, root, HOST, limits)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch, pulse:)
    end

    def self.forking(cache, root, pulse = SILENT)
      launch = Orchestrator::Isolation::ParentLaunch.new(cache, root, HOST)
      Orchestrator::Isolation::ForkPerRun.new(cache, root, launch, advice: Orchestrator::TestRunnerAdvice, pulse:)
    end

    def self.runtime(cache, root, pulse = SILENT, forks: Process.respond_to?(:fork))
      forks ? forking(cache, root, pulse) : ahead(cache, root, pulse)
    end
  end
end
