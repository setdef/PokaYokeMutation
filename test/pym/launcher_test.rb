# frozen_string_literal: true

require_relative("../fixtures/polling")
require_relative("../fixtures/pym_paths")
require_relative("../support/child_processes")
require_relative("../test_helper")
require "pym/launcher"
require "pym/shared_kernel/verification/project/search_path"
require "rbconfig"
require "tmpdir"

module PokaYokeMutation
  # Checks the launcher, which starts pym's app with the user's words, the
  # Ruby that runs the launcher, and the PATH that it started with, which the
  # app's own launcher changes before the app runs. A stand-in records the start in place of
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

    def test_joins_the_job_and_then_starts_the_app_with_the_words_the_ruby_that_runs_the_launcher_and_its_path
      calls = Calls.new
      Launcher.new(["/opt/pym/Pym", "first"], job: calls, process: calls).call(["verify", "--scope", "lib/*.rb"])
      ruby = { SharedKernel::Verification::Project::Ruby::PATH_VARIABLE => RbConfig.ruby, SharedKernel::Verification::Project::Ruby::VERSION_VARIABLE => RUBY_VERSION }
      path = { SharedKernel::Verification::Project::SearchPath::VARIABLE => ENV.fetch("PATH") }

      words = ["/opt/pym/Pym", "first", "verify", "--scope", "lib/*.rb"]

      assert_equal([[:join], [:exec, ruby.merge(path), *words]], calls.made)
    end

    def test_windows_joins_a_job_that_ends_the_app_with_the_launcher_and_other_systems_join_none
      jobs = [true, false].map { |windows| Launcher::JOBS[windows].for_this_process }

      assert_equal([KillOnClose, Unneeded], [jobs.first.class, jobs.last])
    end

    # The launcher with the stand-in app, started in a folder that goes when
    # the block ends, with the variables that +environment+ gives for the
    # folder.
    class Launch
      include ChildProcesses

      def self.in_folder(environment = -> (_folder) { {} })
        Dir.mktmpdir("pym-launcher-") do |folder|
          launch = new(folder)
          launch.start(environment.call(folder))
          yield(launch)
        ensure
          launch&.stop
        end
      end

      def initialize(folder)
        @app = File.join(folder, "app")
        @started = File.join(folder, "started")
        @errors = File.join(folder, "errors")
        @pid = nil
      end

      def start(environment)
        @pid = Process.spawn(environment, *PymPaths::RUBY, "-e", LAUNCHER, "#{@app}.lock", @started, err: @errors)
      end

      def started?
        File.exist?(@started)
      end

      # Whether the app started or the launcher ended without it.
      def settled?
        started? || !running?(@pid)
      end

      def errors
        File.read(@errors)
      end

      def kill_launcher
        kill_and_reap(@pid)
      end

      def app_ended?
        ended_by_lock?(@app)
      end

      # Kills the launcher and the app, and waits for the app to end, so that
      # it has no file open in the folder as the folder goes.
      def stop
        kill_launcher if @pid
        Process.kill(:KILL, Integer(File.read(@started))) if File.size?(@started)
        Polling.within?(SECONDS) { app_ended? } if File.exist?("#{@app}.lock")
      rescue Errno::ESRCH, Errno::EPERM, ArgumentError
        nil
      end
    end

    def test_a_kill_of_the_launcher_ends_the_app
      Launch.in_folder do |launch|
        assert(Polling.within?(SECONDS) { launch.started? }, "The app never started.")
        launch.kill_launcher

        assert(Polling.within?(SECONDS) { launch.app_ended? }, "The app still runs.")
      end
    end

    # The launcher, inside a bundle whose Gemfile lists no gem, so no Fiddle,
    # as a project's that lists only `pym` doesn't. Bundler refuses a plain
    # require of a Fiddle that the bundle doesn't lock, which matters on
    # Windows, where the launcher loads Fiddle.
    def test_the_app_starts_inside_a_bundle_that_holds_no_fiddle
      Launch.in_folder(method(:in_bundle)) do |launch|
        Polling.within?(SECONDS) { launch.settled? }

        assert_predicate(launch, :started?, launch.errors)
      end
    end

    # The environment of a process that sets up the bundle of an empty Gemfile
    # in +folder+ and of no other.
    private def in_bundle(folder)
      gemfile = File.join(folder, "Gemfile")
      File.write(gemfile, "")
      gone = ENV.keys.grep(/\A(?:BUNDLE|BUNDLER)_/).push("RUBYLIB", "GEM_HOME", "GEM_PATH").to_h { |name| [name, nil] }
      { **gone, BUNDLE_GEMFILE: gemfile, RUBYOPT: "-rbundler/setup" }.transform_keys(&:to_s)
    end
  end
end
