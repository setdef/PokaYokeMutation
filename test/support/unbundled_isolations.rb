# frozen_string_literal: true

require_relative("../test_helper")
require_relative("locked_gems")
require "delegate"
require "pym/orchestrator/isolation/ahead_launch"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/fresh_processes"
require "pym/orchestrator/test_runner_advice"

module PokaYokeMutation
  # The isolation adapters, with real launches that start their processes
  # without the bundle's setup (see LockedGems).
  module ::UnbundledIsolations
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

    def self.fresh(cache, root)
      launch = Orchestrator::Isolation::FreshLaunch.new(cache, root, UnbundledProcess.new)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch)
    end

    def self.ahead(cache, root)
      launch = Orchestrator::Isolation::AheadLaunch.new(cache, root, UnbundledProcess.new)
      Orchestrator::Isolation::FreshProcesses.new(cache, root, launch)
    end

    def self.forking(cache, root)
      launch = Orchestrator::Isolation::ParentLaunch.new(cache, root, UnbundledProcess.new)
      Orchestrator::Isolation::ForkPerRun.new(cache, root, launch, advice: Orchestrator::TestRunnerAdvice)
    end

    def self.runtime(cache, root, forks: Process.respond_to?(:fork))
      forks ? forking(cache, root) : ahead(cache, root)
    end
  end
end
