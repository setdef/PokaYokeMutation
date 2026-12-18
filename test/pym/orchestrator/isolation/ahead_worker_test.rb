# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/ahead_process"
require "pym/orchestrator/isolation/ahead_worker"
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/release_pipe"
require "pym/orchestrator/isolation/slotted_run"
require "pym/orchestrator/isolation/worker_pipes"
require "pym/shared_kernel/generic/processes/room"
require "pym/shared_kernel/generic/processes/timer"

module PokaYokeMutation
  # The orchestrator's side of a worker started ahead, with a real Ruby process
  # that runs a script in the worker's place, so it runs on every system.
  class AheadWorkerTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    # A launch that starts nothing, and whose stage, once released, gives what it released.
    class Replacement
      attr_reader :calls

      def initialize
        @calls = []
      end

      def call(folder, slotted, recipe)
        @calls << [folder, slotted.run, recipe]
        self
      end

      def release(run)
        [:released, run]
      end
    end
    private_constant(:Replacement)

    def setup
      super
      @released, writer = IO.pipe
      @release = Orchestrator::Isolation::ReleasePipe.new(writer)
      @folders = []
    end

    def teardown
      @released.close
      @folders.each(&:remove)
    end

    def folder
      Orchestrator::Isolation::FreshFolder.made.tap { |made| @folders << made }
    end

    def worker(script, limit, launch: nil, home: folder)
      child, = scripted_child(script)
      pipes = Orchestrator::Isolation::WorkerPipes.new(@release, ended_output, ended_output)
      room = SharedKernel::Generic::Processes::Room.new(limit)
      process = Orchestrator::Isolation::AheadProcess.new(child, pipes, home)
      Orchestrator::Isolation::AheadWorker.new(process, slot: 2, room:, launch:)
    end

    def started(worker, given, recipe = nil)
      slotted = Orchestrator::Isolation::SlottedRun.new(run: sample_run(8), slot: 2)
      worker.call(given, slotted, recipe).release(sample_run(8))
    end

    def test_a_worker_with_room_left_rests_and_one_without_stops
      roomy = worker("sleep", 2)
      roomy.release("")
      full = worker("sleep", 1)
      full.release("")

      assert_equal([roomy, nil], [roomy.rest, full.rest])
    ensure
      roomy&.stop
    end

    def test_a_worker_that_starts_a_red_rabbit_test_releases_it_with_the_paths_of_its_files
      given = folder
      busy = worker("sleep", 0)
      run_path, results_path, = given.paths(sample_run(7))
      started(busy, given)
      busy.stop
      @release.close

      assert_equal([[run_path, results_path]], @released.read.lines.map { |line| JSON.parse(line) })
    end

    def test_a_worker_that_ended_before_the_release_of_its_next_red_rabbit_test_gives_way_to_another
      launch = Replacement.new
      home = folder
      ended = worker("exit!(4)", 0, launch:, home:)
      ended.take([]) until ended.reaped?
      given = folder

      assert_equal([:released, sample_run(8)], started(ended, given, :recipe))
      assert_equal([[[given, sample_run(8), :recipe]], false], [launch.calls, Dir.exist?(home.path)])
    end

    def test_a_worker_that_ended_gives_its_status
      ended = worker("exit!(4)", 0)
      ended.take([]) until ended.reaped?

      assert_equal(4, ended.ended(SharedKernel::Generic::Processes::Timer.new(1_000)).exit_status)
    end
  end
end
