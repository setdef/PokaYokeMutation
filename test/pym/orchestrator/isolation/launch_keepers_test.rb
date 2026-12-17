# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/child_environment"
require "pym/shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  # The environment of the keeper that leads the group of each project process
  # that the orchestrator starts, with a stand-in for Process, on every system.
  # A keeper is a process that pym starts, so it gets the environment that
  # every such process gets. Where the system has no groups, no keeper starts.
  class LaunchKeepersTest < Minitest::Test
    include ParallelIsolationStandIns

    RECIPE = SharedKernel::Protocol::TestRunnerRecipe.new("minitest")
    private_constant(:RECIPE)

    def setup
      super
      @process = FakeProcess.new
    end

    def keeper_environments
      @process.keeper_spawns.map(&:first)
    end

    def test_the_keeper_of_the_parents_group_starts_in_the_environment_of_every_process_that_pym_starts
      parent = Orchestrator::Isolation::ParentLaunch.new("/cache", "/project", stand_in_host(@process)).call(RECIPE)

      assert_equal([SharedKernel::Protocol::ChildEnvironment.with] * (jobs? ? 0 : 1), keeper_environments)
    ensure
      parent&.stop
    end

    def test_the_keeper_of_a_fresh_processs_group_starts_in_the_environment_of_every_process_that_pym_starts
      fresh = Orchestrator::Isolation::FreshRun.judged(sample_run(7, static: true), Orchestrator::Isolation::FreshFolder.made, 2) { nil }
      fresh.launch(Orchestrator::Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(@process)), RECIPE)

      assert_equal([SharedKernel::Protocol::ChildEnvironment.with] * (jobs? ? 0 : 1), keeper_environments)
    ensure
      fresh&.stop
    end
  end
end
