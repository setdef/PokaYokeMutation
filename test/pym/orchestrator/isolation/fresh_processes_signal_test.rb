# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/noted_folders")
require "minitest/mock"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fresh_launch"
require "pym/orchestrator/isolation/fresh_processes"
require "rbconfig"
require "stringio"

module PokaYokeMutation
  # What a signal leaves behind when it arrives as a fresh process starts: the
  # process ended and the run's folder deleted by the time the adapter returns,
  # wherever the signal lands. The signal is a `Thread#raise`, as a signal's
  # handler makes it, at the points a test names.
  #
  # This class runs serially because its tests replace `FileUtils.remove_entry`, which every thread shares.
  class FreshProcessesSignalTest < Minitest::Test
    include IsolationStandIns

    # A launch that signals the launching thread as the real launch returns,
    # and so before the watch that it returns, if it returns one, is in the
    # set that waits on it.
    class SignalledLaunch
      def initialize(launch)
        @launch = launch
      end

      def ahead(window)
        @launch.ahead(window)
      end

      def for_green_rabbit_test
        self
      end

      def call(*)
        @launch.call(*).tap { Thread.current.raise(Interrupt) }
      end
    end
    private_constant(:SignalledLaunch)

    def setup
      @folders = NotedFolders.new
      @process = Waiting.new(self)
    end

    def teardown
      @folders.remove_remaining
    end

    def config
      Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", concurrency: 1)
    end

    def isolation(launch = fresh_launch, log: Orchestrator::Log.new($stderr))
      folders = Orchestrator::Isolation::RunFolders.new(log:, set: @folders)
      Orchestrator::Isolation::FreshProcesses.new("/cache", Dir.pwd, launch, folders:).tap { |adapter| adapter.start(config) }
    end

    def fresh_launch
      Orchestrator::Isolation::FreshLaunch.new("/cache", Dir.pwd, SharedKernel::Generic::Processes::Host.with(@process))
    end

    def signalled_isolation
      @folders = NotedFolders.new { Thread.current.raise(Interrupt) }
      isolation
    end

    def leftovers
      [@folders.remaining, [@process.pid].compact.all? { |pid| ended?(pid) }]
    end

    def ended?(pid)
      Process.wait(pid, Process::WNOHANG)
      false
    rescue Errno::ECHILD
      true
    end

    def test_a_signal_after_the_launch_returns_ends_the_process_and_deletes_the_folder
      adapter = isolation(SignalledLaunch.new(fresh_launch))

      assert_raises(Interrupt) { adapter.run_all([sample_run(7, static: true)]) { nil } }
      assert_equal([[], true], leftovers)
    end

    def test_a_signal_after_the_green_rabbit_tests_launch_returns_ends_the_process_and_deletes_the_folder
      adapter = isolation(SignalledLaunch.new(fresh_launch))

      assert_raises(Interrupt) { adapter.green_rabbit_test(config) }
      assert_equal([[], true], leftovers)
    end

    def test_a_signal_as_a_runs_folder_is_made_leaves_no_folder_and_no_process
      assert_raises(Interrupt) { signalled_isolation.run_all([sample_run(7, static: true)]) { nil } }

      assert_equal([[], true], leftovers)
    end

    def test_a_signal_as_the_green_rabbit_tests_folder_is_made_leaves_no_folder_and_no_process
      assert_raises(Interrupt) { signalled_isolation.green_rabbit_test(config) }

      assert_equal([[], true], leftovers)
    end

    def test_a_folder_that_cant_be_deleted_when_a_signal_stops_the_run_is_named_in_the_adapters_log
      lines = StringIO.new
      launch = SignalledLaunch.new(fresh_launch)
      adapter = isolation(launch, log: Orchestrator::Log.new(lines, "warn"))

      interrupted_without_deleting(adapter)

      assert_match(left_folder, lines.string)
    end

    private def interrupted_without_deleting(adapter)
      refused = -> (path, force = false) { force ? nil : raise(Errno::EACCES, path) }

      FileUtils.stub(:remove_entry, refused) do
        assert_raises(Interrupt) { adapter.run_all([sample_run(7, static: true)]) { nil } }
      end
    end

    private def left_folder
      folder = Regexp.escape(@folders.remaining.first.to_s)
      /\ALeft the folder #{folder}: it couldn't be deleted \(Permission denied/
    end
  end
end
