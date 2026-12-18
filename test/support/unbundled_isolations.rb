# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require "delegate"
require "etc"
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

    # A launch of the fork parent that gives its workers the limit that it was made with, in
    # place of the configuration's, so that a test makes the adapter of either system with its
    # limit, as a launch ahead takes its limit where it is made.
    class ReusingLaunch < SimpleDelegator
      def initialize(launch, reuse)
        super(launch)
        @reuse = reuse
      end

      def call(recipe, _configured)
        __getobj__.call(recipe, @reuse)
      end
    end

    def self.fresh(cache, root, pulse = SILENT)
      launch = Orchestrator::Isolation::FreshLaunch.new(cache, root, HOST)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch, pulse:)
    end

    def self.ahead(cache, root, pulse = SILENT, limits: Orchestrator::Isolation::WorkerLimits.new)
      launch = Orchestrator::Isolation::AheadLaunch.new(cache, root, HOST, limits:)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch, pulse:)
    end

    def self.forking(cache, root, pulse = SILENT, reuse: 1)
      launch = ReusingLaunch.new(Orchestrator::Isolation::ParentLaunch.new(cache, root, HOST), reuse)
      Orchestrator::Isolation::ForkPerRun.new(cache, root, launch, advice: Orchestrator::TestRunnerAdvice, pulse:)
    end

    # The adapter for the system's runtime red rabbits, whose workers each run at most +reuse+ red
    # rabbit tests.
    def self.runtime(cache, root, pulse = SILENT, forks: Process.respond_to?(:fork), reuse: 1)
      return forking(cache, root, pulse, reuse:) if forks

      ahead(cache, root, pulse, limits: Orchestrator::Isolation::WorkerLimits.new(Etc.nprocessors, reuse))
    end
  end
end
