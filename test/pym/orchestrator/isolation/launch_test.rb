# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"
require "tmpdir"

module PokaYokeMutation
  # How the orchestrator starts its project processes, with a stand-in for
  # Process, on every system: the parent that forks, and a fresh process for a
  # static red rabbit's test.
  class LaunchTest < Minitest::Test
    include ParallelIsolationStandIns

    RECIPE = SharedKernel::Protocol::TestRunnerRecipe.new("minitest")
    ACTIVE = SharedKernel::Protocol::ActiveRedRabbitVariable::NAME
    WORKER = SharedKernel::Protocol::WorkerVariable::NAME
    private_constant(:RECIPE, :ACTIVE, :WORKER)

    def setup
      super
      @process = FakeProcess.new
    end

    def spawned
      _, environment, *argv, options = own_spawn(@process)
      [environment, argv, options]
    end

    # The parent runs no test, so it has no slot: each child that it forks
    # takes one.
    def test_the_parent_starts_with_no_red_rabbit_active_no_slot_and_its_results_on_a_descriptor_of_their_own
      parent = Orchestrator::Isolation::ParentLaunch.new("/cache", "/project", stand_in_host(@process)).call(RECIPE)
      environment, argv, = spawned

      assert_equal(SharedKernel::Protocol::ChildEnvironment.with(ACTIVE => nil, WORKER => nil), environment)
      assert_equal(%w[fork-parent /cache minitest {}], argv.last(6).first(4))
      assert_match(/\A\d+\z/, argv[-2])
    ensure
      parent&.stop
    end

    def parent_spawned
      parent = Orchestrator::Isolation::ParentLaunch.new("/cache", "/project", stand_in_host(@process)).call(RECIPE)
      [*spawned, parent]
    end

    def test_the_parent_runs_in_the_project_with_its_output_in_files_and_in_the_group_of_its_keeper
      _, argv, options, parent = parent_spawned

      _, errors = Orchestrator::Isolation::OutputFiles.new(argv.last).paths("parent")

      assert_equal([File::NULL, errors], options.values_at(:out, :err))
      group = in_kept_group

      assert_equal(["/project", group], [options[:chdir], options.slice(*group.keys)])
    ensure
      parent&.stop
    end

    def test_the_parent_gets_its_results_pipe_and_the_orchestrator_closes_its_own_end_of_it
      _, _, options, parent = parent_spawned
      output = options.keys.find { |key| key.is_a?(IO) }

      assert_equal([output, true], [options[output], output.closed?])
    ensure
      parent&.stop
    end

    def fresh_spawned
      fresh = Orchestrator::Isolation::FreshRun.judged(sample_run(7, static: true), Orchestrator::Isolation::FreshFolder.made, 2) { nil }
      fresh.launch(Orchestrator::Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(@process)), RECIPE)
      environment, argv, options = spawned
      [environment, argv[-2], options, fresh]
    end

    def test_a_fresh_process_starts_with_its_red_rabbit_active_its_slot_and_its_run_in_a_file
      environment, run_file, _, fresh = fresh_spawned

      assert_equal(SharedKernel::Protocol::ChildEnvironment.with(ACTIVE => "7", WORKER => "2"), environment)
      assert_equal(sample_run(7, static: true), SharedKernel::Verification::RedRabbitTest.from_json(File.read(run_file)))
    ensure
      fresh&.stop
    end

    def test_a_fresh_process_starts_in_the_process_group_of_its_keeper_where_the_system_has_that
      _, _, options, fresh = fresh_spawned
      group = in_kept_group

      assert_equal([keeping, group], [@process.calls.take(keeping.size), options.slice(*group.keys)])
    ensure
      fresh&.stop
    end

    def test_a_fresh_process_runs_in_the_project_with_its_output_nowhere_and_its_errors_on_a_pipe
      _, _, options, fresh = fresh_spawned

      streams = [options[:in], options[:chdir], options[:out], options[:err].closed?]

      assert_equal([File::NULL, "/project", File::NULL, true], streams)
    ensure
      fresh&.stop
    end

    # A process that exited with status 1 before it wrote anything.
    class Exited
      def initialize
        @running = false
      end

      def running?
        @running
      end

      def stop
        nil
      end

      def status
        IsolationStandIns::Exit.new(nil, 1)
      end
    end
    private_constant(:Exited)

    def landed(folder)
      results = []
      fresh = running_fresh(folder, Exited.new, SharedKernel::Generic::Processes::Timer.new(30_000)) { |*landing| results << landing }
      fresh.finish
      results.first
    end

    def test_a_fresh_run_whose_process_wrote_nothing_has_no_messages_and_leaves_no_folder
      folder = Orchestrator::Isolation::FreshFolder.made
      path = File.dirname(folder.paths(sample_run(7, static: true)).first)
      messages, ending = landed(folder)

      seen = [messages.results.size, messages.ended?, ending.exit_status, File.exist?(path)]

      assert_equal([0, false, 1, false], seen)
    end

    def test_a_fresh_run_has_started_a_poka_yoke_once_its_results_begin_with_a_whole_start
      folder = Orchestrator::Isolation::FreshFolder.made
      results = folder.paths(sample_run(7, static: true)).last
      started = [folder.started?]
      File.binwrite(results, '{"started":')
      started << folder.started?
      File.binwrite(results, %({"started":{}}\n{"finished":))
      started << folder.started?

      assert_equal([false, false, true], started)
    ensure
      folder&.remove
    end

    def test_the_fresh_adapter_needs_starting_first_and_stops_without_a_start
      isolation = Orchestrator::Isolation::FreshProcesses.new("/cache")

      assert_raises(SharedKernel::Protocol::RunMessages::Error) { isolation.run_all([sample_run]) { nil } }
      assert_nil(isolation.stop)
    end
  end
end
