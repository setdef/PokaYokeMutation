# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/isolation/parent_pipes"
require "pym/orchestrator/isolation/parent_process"
require "pym/shared_kernel/generic/processes/child_process"
require "tmpdir"

module PokaYokeMutation
  # What stopping the parent that forks leaves undone when one step of it
  # raises: none of the others.
  class ParentProcessCleanupTest < Minitest::Test
    parallelize_me!

    # Stands in for the pipe of a parent's runs, whose closing raises `error`.
    class FailingPipe
      def initialize(error)
        @error = error
      end

      def close
        raise(@error)
      end
    end
    private_constant(:FailingPipe)

    # Stands in for the parent's process, and notes each end it was asked for.
    class RecordingChild
      attr_reader :calls

      def initialize
        @calls = []
      end

      def reap(seconds)
        @calls << [:reap, seconds]
      end

      def stop
        @calls << :stop
      end
    end
    private_constant(:RecordingChild)

    def failing(child, folder)
      results, writer = IO.pipe
      writer.close
      pipes = Orchestrator::Isolation::ParentPipes.new(commands: FailingPipe.new(IOError), results:)
      [Orchestrator::Isolation::ParentProcess.new(child, pipes, folder, 3), results]
    end

    def test_a_parent_whose_runs_pipe_fails_to_close_is_still_ended_and_its_folder_deleted_before_the_error_raises
      folder = Dir.mktmpdir("pym-fork-")
      child = RecordingChild.new
      parent, results = failing(child, folder)

      assert_raises(IOError) { parent.stop }
      assert_equal(
        [[[:reap, SharedKernel::Generic::Processes::ChildProcess::ENDING_SECONDS], :stop], true, false],
        [child.calls, results.closed?, Dir.exist?(folder)]
      )
    ensure
      FileUtils.remove_entry(folder, true) if folder
    end
  end
end
