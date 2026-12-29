# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  # The PATH that a person started `pym` with is the one that every process that
  # runs the project's code starts with, where Fledge's launcher put the app's
  # Ruby first on the app's. A stand-in for Process records each start, on every
  # system.
  class LaunchPathTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    parallelize_me!

    include IsolationStandIns

    RECIPE = SharedKernel::Protocol::TestRunnerRecipe.new("minitest")
    SEARCH_PATH = "/opt/ruby/bin:/usr/bin"
    STARTED = Isolation::Program.new(ruby: RbConfig.ruby, search_path: SEARCH_PATH)
    private_constant(:RECIPE, :SEARCH_PATH, :STARTED)

    def setup
      super
      @process = FakeProcess.new
    end

    def started_with(launch, run = sample_run(7, static: true), slot = 2)
      fresh = Isolation::FreshRun.judged(run, Isolation::FreshFolder.made, slot) { nil }
      fresh.launch(launch, RECIPE)
      own_spawn(@process)[1]
    ensure
      fresh&.stop
    end

    def test_the_parent_starts_with_the_path_of_its_program
      parent = Isolation::ParentLaunch.new(
        "/cache",
        "/project",
        stand_in_host(@process),
        program: STARTED
      ).call(RECIPE)

      assert_equal(SEARCH_PATH, own_spawn(@process)[1]["PATH"])
    ensure
      parent&.stop
    end

    def test_the_parent_starts_with_the_path_that_it_inherits_when_its_program_has_none
      parent = Isolation::ParentLaunch.new("/cache", "/project", stand_in_host(@process)).call(RECIPE)

      refute_includes(own_spawn(@process)[1], "PATH")
    ensure
      parent&.stop
    end

    def test_a_fresh_process_starts_with_the_path_of_its_program
      environment = started_with(
        Isolation::FreshLaunch.new(
          "/cache",
          "/project",
          stand_in_host(@process),
          program: STARTED
        )
      )

      assert_equal(SEARCH_PATH, environment["PATH"])
    end

    def test_a_fresh_process_starts_with_the_path_that_it_inherits_when_its_program_has_none
      environment = started_with(Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(@process)))

      refute_includes(environment, "PATH")
    end

    def test_a_process_ahead_of_its_run_starts_with_the_path_of_its_program
      launch = Isolation::AheadLaunch.new("/cache", "/project", stand_in_host(@process), program: STARTED)

      assert_equal(SEARCH_PATH, started_with(launch, sample_run(7), 1)["PATH"])
    end

    def test_the_green_rabbit_tests_process_starts_with_the_path_of_its_program
      launch = Isolation::AheadLaunch.new(
        "/cache",
        "/project",
        stand_in_host(@process),
        program: STARTED
      ).for_green_rabbit_test

      assert_equal(SEARCH_PATH, started_with(launch, sample_run(7), 1)["PATH"])
    end
  end
end
