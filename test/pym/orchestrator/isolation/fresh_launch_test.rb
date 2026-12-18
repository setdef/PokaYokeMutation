# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "delegate"
require "minitest/mock"
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # What the launch of a fresh process leaves behind when something fails, once
  # the run is stopped, as the set of runs stops it, with a stand-in for
  # Process, on every system.
  #
  # This class runs serially because its tests replace `Dir.mktmpdir` and `IO.pipe`, which every thread shares.
  class FreshLaunchTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    include IsolationStandIns

    class Noting < IsolationStandIns::Interrupted
      attr_reader :folder_stood_at_kill, :out

      def initialize(poka_yoke, folder)
        super(poka_yoke)
        @folder = folder
      end

      def spawn(*arguments)
        @out = arguments.last[:err] unless IsolationStandIns.keeper?(arguments)
        super
      end

      def note_kill
        @folder_stood_at_kill = Dir.exist?(@folder.call)
      end
    end

    # This system's way of ending a process, which has the process note the
    # folder as the kill comes, whatever the kill reaches: a group, or a job.
    class NotingSystem < SimpleDelegator
      def kill(id, process)
        process.note_kill
        __getobj__.kill(id, process)
      end
    end
    private_constant(:Noting, :NotingSystem)

    def setup
      super
      @temporary = Dir.mktmpdir("pym-launch-test-")
    end

    def teardown
      FileUtils.remove_entry(@temporary)
    end

    def launched_with(process, expected, kind = Isolation::FreshLaunch, static: true, host: SharedKernel::Generic::Processes::Host.with(process))
      folder = Dir.method(:mktmpdir)
      in_temporary = -> (prefix) { folder.call(prefix, @temporary) }
      fresh = Dir.stub(:mktmpdir, in_temporary) do
        Isolation::FreshRun.judged(sample_run(7, static:), Isolation::FreshFolder.made, 0) { nil }
      end
      launch = kind.new("/cache", @temporary, host)

      assert_raises(expected) { fresh.launch(launch, SharedKernel::Protocol::TestRunnerRecipe.new("minitest")) }
      fresh.stop
    end

    def run_folder
      File.join(@temporary, Dir.children(@temporary).first)
    end

    # A thread made while signals are deferred keeps them deferred, and
    # Ruby waits for its threads as it exits, so a waiter made in the launch
    # would keep the program running past a second Ctrl-C.
    def test_no_thread_waits_on_a_launched_process
      process = Waiting.new(self)
      fresh = Isolation::FreshRun.judged(sample_run(7, static: true), Isolation::FreshFolder.made, 0) { nil }
      fresh.launch(
        Isolation::FreshLaunch.new("/cache", @temporary, SharedKernel::Generic::Processes::Host.with(process)), SharedKernel::Protocol::TestRunnerRecipe.new("minitest")
      )

      assert_empty(Thread.list.grep(Process::Waiter).select { |waiter| waiter.pid == process.pid })
    ensure
      fresh&.stop
    end

    def test_a_launch_that_fails_leaves_no_folder
      launched_with(IsolationStandIns::RefusingProcess.new, Errno::ENOENT)

      assert_empty(Dir.children(@temporary))
    end

    def test_a_launch_ahead_of_its_run_that_fails_leaves_no_folder_and_no_pipe_open
      pipes = pipes_made do
        launched_with(IsolationStandIns::RefusingProcess.new, Errno::ENOENT, Isolation::AheadLaunch, static: false)
      end

      assert_equal([[], [true] * 6], [Dir.children(@temporary), pipes.map(&:closed?)])
    end

    def test_a_launch_ahead_refuses_a_static_red_rabbits_run_before_it_starts_a_process_and_leaves_no_folder
      launched_with(IsolationStandIns::RefusingProcess.new, ArgumentError, Isolation::AheadLaunch)

      assert_empty(Dir.children(@temporary))
    end

    def test_a_launch_for_each_run_starts_no_process_ahead_and_starts_the_green_rabbit_tests_process_itself
      launch = Isolation::FreshLaunch.new("/cache", @temporary)

      assert_equal([0, launch], [launch.ahead(4), launch.for_green_rabbit_test])
    end

    # Processes that load beside the runs slow them down once the runs keep
    # every processor busy.
    def test_a_launch_ahead_starts_ahead_on_the_processors_the_runs_leave_free_and_never_more_than_the_runs
      host = SharedKernel::Generic::Processes::Host.with(Process)
      launch = Isolation::AheadLaunch.new("/cache", @temporary, host, limits: Isolation::WorkerLimits.new(8))

      assert_equal([1, 4, 2, 0, 0], [1, 4, 6, 8, 9].map { |window| launch.ahead(window) })
    end

    def test_a_launch_ahead_starts_the_green_rabbit_tests_process_for_the_green_rabbit_test
      assert_instance_of(Isolation::FreshLaunch, Isolation::AheadLaunch.new("/cache", @temporary).for_green_rabbit_test)
    end

    def test_an_interrupt_as_the_process_starts_waits_for_the_run_to_hold_it_and_stop_ends_it_before_deleting_the_folder
      process = Noting.new(self, -> { run_folder })
      system = NotingSystem.new(SharedKernel::Generic::Processes::ProcessGroup::SYSTEM)
      launched_with(process, Interrupt, host: SharedKernel::Generic::Processes::Host.new(process:, system:))

      assert_equal([true, true, []], [process.folder_stood_at_kill, process.out.closed?, Dir.children(@temporary)])
      assert_raises(Errno::ECHILD) { Process.wait(process.pid) }
    end
  end
end
