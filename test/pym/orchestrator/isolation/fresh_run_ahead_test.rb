# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/ahead_process"
require "pym/orchestrator/isolation/ahead_worker"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_run"
require "pym/orchestrator/isolation/fresh_run/ahead"
require "pym/orchestrator/isolation/release_pipe"
require "pym/orchestrator/isolation/worker_pipes"
require "pym/shared_kernel/generic/processes/room"
require "pym/shared_kernel/generic/processes/timer"

module PokaYokeMutation
  # A fresh run whose worker started ahead of it: it waits, with no time limit,
  # until it is released, and a stop before then ends the worker and deletes
  # the folder. A stand-in stands for the worker's process.
  class FreshRunAheadTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    # A process that still runs, and notes each stop.
    class Child
      attr_reader :calls

      def initialize
        @calls = []
      end

      def stop
        @calls << :stop
      end
    end
    private_constant(:Child)

    # A launch that starts nothing and hands the run +stage+.
    class GivenLaunch
      def initialize(stage)
        @stage = stage
      end

      def call(_folder, _slotted, _recipe)
        @stage
      end
    end
    private_constant(:GivenLaunch)

    def setup
      super
      @folder = Orchestrator::Isolation::FreshFolder.made
      @path = File.dirname(@folder.paths(sample_run(7)).first)
      @child = Child.new
      @released, writer = IO.pipe
      stage = Orchestrator::Isolation::FreshRun::Ahead.new(@folder, worker(writer), "")
      @fresh = Orchestrator::Isolation::FreshRun.new(sample_run(7), @folder, 0) { nil }
      @fresh.launch(GivenLaunch.new(stage), nil)
    end

    def worker(writer)
      pipes = Orchestrator::Isolation::WorkerPipes.new(
        Orchestrator::Isolation::ReleasePipe.new(writer), ended_output, ended_output
      )
      room = SharedKernel::Generic::Processes::Room.new(1)
      process = Orchestrator::Isolation::AheadProcess.new(@child, pipes, Orchestrator::Isolation::FreshFolder.made)
      Orchestrator::Isolation::AheadWorker.new(process, slot: 0, room:, launch: nil)
    end

    def teardown
      @fresh.stop
      @released.close
      @folder.remove
    end

    def test_a_run_started_ahead_needs_no_look_and_is_never_done_until_it_is_released
      assert_equal([true, nil, false], [@fresh.ahead?, @fresh.wake_in, @fresh.done?])
    end

    def test_a_released_run_sends_its_process_one_line_and_starts_its_limit_for_starting
      @fresh.release

      assert_equal(
        [false, "\n", SharedKernel::Generic::Processes::Timer::POLL_SECONDS],
        [@fresh.ahead?, @released.gets, @fresh.wake_in]
      )
    end

    def test_a_stop_before_the_release_ends_the_process_releases_nothing_and_deletes_the_folder
      @fresh.stop

      assert_equal([[:stop], "", false], [@child.calls, @released.read, Dir.exist?(@path)])
    end
  end
end
