# frozen_string_literal: true

require_relative("../fixtures/polling")
require_relative("../fixtures/pym_paths")
require_relative("../support/child_processes")
require_relative("../test_helper")
require "pym/launcher"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # Checks the launcher, which starts pym's app with the user's words and the
  # Ruby that runs the launcher. A stand-in records the start in place of
  # the system's exec, and a stand-in app, a Ruby program that holds a lock
  # on a file while it runs, shows whether a KILL of the launcher ends it.
  class LauncherTest < Minitest::Test
    include ChildProcesses

    KillOnClose = SharedKernel::Generic::Processes::Job::KillOnClose
    Unneeded = SharedKernel::Generic::Processes::Job::Unneeded
    private_constant(:KillOnClose, :Unneeded)

    parallelize_me!

    # What the launcher does with the system: each call, in order.
    class Calls
      attr_reader(:made)

      def initialize
        @made = []
      end

      def join
        @made << [:join]
        nil
      end

      def exec(*words)
        @made << [:exec, *words]
      end
    end

    # Takes a lock on the file it is given, says so by writing its process ID
    # to a second file, and waits until it is killed.
    APP = <<~RUBY
      lock = File.open(ARGV[0], "w")
      lock.flock(File::LOCK_EX)
      File.write(ARGV[1], Process.pid.to_s)
      sleep
    RUBY
    # Runs the launcher with a stand-in app: the Ruby that runs this, with
    # the program above.
    LAUNCHER = <<~RUBY.freeze
      require "pym/launcher"
      module PokaYokeMutation
        Launcher.new([#{RbConfig.ruby.dump}, "-e", #{APP.dump}]).call(ARGV)
      end
    RUBY
    SECONDS = 20
    private_constant(:APP, :LAUNCHER, :SECONDS)

    def test_joins_the_job_and_then_starts_the_app_with_the_words_and_the_ruby_that_runs_the_launcher
      calls = Calls.new
      Launcher.new(["/opt/pym/Pym", "first"], job: calls, process: calls).call(["verify", "--scope", "lib/*.rb"])
      ruby = { SharedKernel::Verification::Project::Ruby::PATH_VARIABLE => RbConfig.ruby, SharedKernel::Verification::Project::Ruby::VERSION_VARIABLE => RUBY_VERSION }

      assert_equal([[:join], [:exec, ruby, "/opt/pym/Pym", "first", "verify", "--scope", "lib/*.rb"]], calls.made)
    end

    def test_windows_joins_a_job_that_ends_the_app_with_the_launcher_and_other_systems_join_none
      jobs = [true, false].map { |windows| Launcher::JOBS[windows].for_this_process }

      assert_equal([KillOnClose, Unneeded], [jobs.first.class, jobs.last])
    end

    def test_a_kill_of_the_launcher_ends_the_app
      Dir.mktmpdir("pym-launcher-") do |folder|
        app = File.join(folder, "app")
        started = File.join(folder, "started")
        pid = Process.spawn(*PymPaths::RUBY, "-e", LAUNCHER, "#{app}.lock", started)

        assert(Polling.within?(SECONDS) { File.exist?(started) }, "The app never started.")
        kill_and_reap(pid)

        assert(Polling.within?(SECONDS) { ended_by_lock?(app) }, "The app still runs.")
      ensure
        end_app(started)
      end
    end

    # Kills the stand-in app when a test fails with it running, so that the
    # folder it holds a file in can be deleted.
    private def end_app(started)
      Process.kill(:KILL, Integer(File.read(started))) if File.size?(started)
    rescue Errno::ESRCH, Errno::EPERM, ArgumentError
      nil
    end
  end
end
