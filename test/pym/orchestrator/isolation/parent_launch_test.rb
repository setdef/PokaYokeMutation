# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/noted_folders")
require "minitest/mock"
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"
require "rbconfig"

module PokaYokeMutation
  # What the launch of the fork parent leaves behind when the system refuses to
  # start the process, with a stand-in for Process, on every system.
  #
  # This class runs serially because its tests replace `IO.pipe`, which every thread shares.
  class ParentLaunchTest < Minitest::Test
    include IsolationStandIns

    def setup
      super
      @folders = NotedFolders.new
    end

    def teardown
      @folders.remove_remaining
    end

    def refused_launch
      pipes_made { launch }
    end

    def launch
      host = SharedKernel::Generic::Processes::Host.with(RefusingProcess.new)
      refusing = Orchestrator::Isolation::ParentLaunch.new("/cache", "/nonexistent-root", host, folders: @folders)

      assert_raises(Errno::ENOENT) { refusing.call(SharedKernel::Protocol::TestRunnerRecipe.new("minitest")) }
    end

    def test_a_launch_that_fails_leaves_no_folder
      refused_launch

      assert_empty(@folders.remaining)
    end

    def test_a_launch_that_fails_leaves_no_pipe_open
      pipes = refused_launch

      assert_equal([true] * 4, pipes.map(&:closed?))
    ensure
      pipes&.each { |pipe| pipe.close unless pipe.closed? }
    end

    def launched_with(process, expected, deferred: false)
      launch = Orchestrator::Isolation::ParentLaunch.new(
        "/cache",
        Dir.pwd,
        SharedKernel::Generic::Processes::Host.with(process),
        folders: @folders
      )
      parent = nil
      launching = -> { parent = launch.call(SharedKernel::Protocol::TestRunnerRecipe.new("minitest")) }
      assert_raises(expected) { deferred ? Orchestrator::ProcessControl::Deferred.signals { launching.call } : launching.call }
      parent
    end

    def ended?(pid)
      Process.wait(pid, Process::WNOHANG)
      false
    rescue Errno::ECHILD
      true
    end

    def test_an_interrupt_as_the_process_starts_waits_for_a_parent_that_ends_the_process_and_deletes_the_folder
      process = Interrupted.new(self)
      launched_with(process, Interrupt, deferred: true).stop

      assert_equal([[], true], [@folders.remaining, ended?(process.pid)])
    end
  end
end
