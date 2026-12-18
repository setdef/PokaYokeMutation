# frozen_string_literal: true

require_relative("../../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/cli/verify/isolations"
require "pym/orchestrator/cli/verify/stages"
require "pym/shared_kernel/generic/processes/pulse"
require "pym/shared_kernel/verification/project"
require "pym/shared_kernel/verification/project/ruby"
require "stringio"

module PokaYokeMutation
  # What starts the process of each red rabbit test, and with which Ruby. A
  # static red rabbit has to be active before its file loads, and a runtime red
  # rabbit only before its poka-yokes run, so only a runtime red rabbit's
  # process can load ahead of its red rabbit test where the system has no fork.
  # Every process that loads the project's code runs the project's Ruby.
  #
  # This class runs serially because its tests replace
  # `PokaYokeMutation::Orchestrator::Isolation::FreshProcesses.new`, which every
  # thread shares.
  class VerifyIsolationsTest < Minitest::Test
    # A Ruby that isn't the one that runs the suite, as the project's can be.
    RUBY = SharedKernel::Verification::Project::Ruby.new(path: "/opt/project-ruby/bin/ruby", version: "4.0.2")
    PULSE = SharedKernel::Generic::Processes::Pulse.silent
    private_constant(:RUBY, :PULSE)

    PATH = "/opt/project-ruby/bin:/usr/bin"
    private_constant(:PATH)

    def isolations(forks:, **limits)
      project = SharedKernel::Verification::Project.new(root: Dir.pwd, ruby: RUBY, search_path: PATH)
      adapters = Orchestrator::CLI::Verify::Isolations.new(project, forks:, **limits)
      adapters.for("/cache", PULSE)
    end

    # A stand-in for a launch class's new, which records what it was given in
    # `given` and gives the class's name for the launch.
    def recorder(given, name)
      -> (*arguments, **options) { (given[name] = [arguments, options]) && name }
    end

    def launched(given, outer, inner, forks:, **limits)
      Orchestrator::Isolation.const_get(outer).stub(:new, recorder(given, outer)) do
        Orchestrator::Isolation.const_get(inner).stub(:new, recorder(given, inner)) { isolations(forks:, **limits) }
      end
    end

    # Where the system has no fork, the orchestrator keeps each worker started
    # ahead to the limit that it is given, and to one red rabbit test without one.
    def test_where_the_system_has_no_fork_the_launch_ahead_gets_the_workers_limits
      limits = Orchestrator::Isolation::WorkerLimits.new(8, 3)
      given = {}
      launched(given, :AheadLaunch, :FreshLaunch, forks: false, limits:)
      unlimited = {}
      launched(unlimited, :AheadLaunch, :FreshLaunch, forks: false)

      assert_equal([limits, 1], [given[:AheadLaunch].last[:limits], unlimited[:AheadLaunch].last[:limits].reuse])
    end

    def test_where_the_system_has_no_fork_only_a_runtime_red_rabbits_process_starts_ahead_of_its_run
      given = []
      adapter = -> (*arguments, **) { given << arguments }
      Orchestrator::Isolation::FreshProcesses.stub(:new, adapter) { launched({}, :AheadLaunch, :FreshLaunch, forks: false) }

      assert_equal([["/cache", Dir.pwd, :AheadLaunch], ["/cache", Dir.pwd, :FreshLaunch]], given)
    end

    def test_every_adapter_gets_the_pulse_that_it_waits_on
      [true, false].each do |forks|
        pulses = []
        adapter = -> (*_, **options) { pulses << options[:pulse] }
        Orchestrator::Isolation::ForkPerRun.stub(:new, adapter) do
          Orchestrator::Isolation::FreshProcesses.stub(:new, adapter) { launched({}, :ParentLaunch, :FreshLaunch, forks:) }
        end

        assert_equal([PULSE, PULSE], pulses)
      end
    end

    def test_where_the_system_forks_the_parent_and_the_static_red_rabbits_processes_run_the_projects_ruby
      given = {}
      launched(given, :ParentLaunch, :FreshLaunch, forks: true)

      assert_equal([RUBY.path] * 2, [given[:ParentLaunch].last[:program].ruby, given[:FreshLaunch].last[:program].ruby])
    end

    def test_where_the_system_forks_every_process_starts_with_the_path_that_the_command_was_started_with
      given = {}
      launched(given, :ParentLaunch, :FreshLaunch, forks: true)

      assert_equal(
        [PATH] * 2,
        [given[:ParentLaunch].last[:program].search_path, given[:FreshLaunch].last[:program].search_path]
      )
    end

    def test_where_the_system_has_no_fork_every_process_starts_with_the_path_that_the_command_was_started_with
      given = {}
      launched(given, :AheadLaunch, :FreshLaunch, forks: false)

      assert_equal(
        [PATH] * 2,
        [given[:AheadLaunch].last[:program].search_path, given[:FreshLaunch].last[:program].search_path]
      )
    end

    def test_where_the_system_has_no_fork_every_process_runs_the_projects_ruby
      given = {}
      launched(given, :AheadLaunch, :FreshLaunch, forks: false)

      assert_equal([RUBY.path] * 2, [given[:AheadLaunch].last[:program].ruby, given[:FreshLaunch].last[:program].ruby])
    end
  end
end
