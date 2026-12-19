# frozen_string_literal: true

require_relative("../fixtures/lean_ruby")
require_relative("../test_helper")
require_relative("locked_gems")
require_relative("system_stand_ins")
require "minitest/mock"
require "pym/orchestrator/isolation/fresh_run"
require "pym/orchestrator/isolation/fresh_run/running"
require "pym/shared_kernel/generic/processes/host"
require "pym/shared_kernel/generic/processes/kept_group"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/process_group"
require "pym/shared_kernel/verification/poka_yoke"
require "pym/shared_kernel/verification/poka_yoke_result"
require "pym/shared_kernel/verification/red_rabbit"
require "pym/shared_kernel/verification/red_rabbit_test"

module PokaYokeMutation
  # Stand-ins for what the isolation code drives, so its tests run on every
  # system: a record of the calls it makes to Process, and real processes that
  # write scripted lines, in place of forked children.
  module ::IsolationStandIns
    include SystemStandIns

    def self.keeper?(arguments)
      arguments[1] == "/bin/sh"
    end

    # Every pipe that the block makes with IO.pipe, both ends of each. The
    # process's lifeline, which a launch opens the first time it starts a
    # keeper and holds until the process ends, opens before the block, so that
    # it counts as no pipe of the block's, whichever test of the process runs
    # first.
    def pipes_made(&)
      process = FakeProcess.new
      stand_in_system(process).keep({}, process)
      made = []
      real = IO.method(:pipe)
      IO.stub(:pipe, -> { real.call.tap { |ends| made.concat(ends) } }, &)
      made
    end

    # How a process that a stand-in "started" ended.
    Exit = Struct.new(:termsig, :exitstatus)
    public_constant(:Exit)

    # Records each call it gets, and answers fork and spawn with a made-up
    # process ID, without running anything. Its process has ended with status
    # 0, as wait2 says.
    class FakeProcess
      PID = 4242
      KEEPER = 4343
      public_constant(:PID, :KEEPER)

      # +keeper_spawns+ holds the arguments of each spawn of a keeper, whose
      # call is [:spawn, :keeper].
      attr_reader :calls, :keeper_spawns

      # Without a +kill_error+, the first kill of a group ends everything in
      # it, so each later kill of it finds nothing to end.
      def initialize(kill_error: nil, setpgid_error: nil, spawn_error: nil, pgrp: nil, seconds_a_look_takes: 0)
        @calls = []
        @ended_groups = []
        @seconds_a_look_takes = seconds_a_look_takes
        @now = 0
        @keeper_spawns = []
        @kill_error = kill_error
        @setpgid_error = setpgid_error
        @spawn_error = spawn_error
        @pgrp = pgrp
      end

      def fork(&)
        @calls << [:fork]
        PID
      end

      def spawn(*arguments)
        keeper = IsolationStandIns.keeper?(arguments)
        if keeper
          @keeper_spawns << arguments
          @calls << %i[spawn keeper]
        else
          @calls << [:spawn, *arguments]
        end
        raise(@spawn_error) if @spawn_error

        keeper ? KEEPER : PID
      end

      def setpgid(*arguments)
        @calls << [:setpgid, *arguments]
        raise(@setpgid_error) if @setpgid_error
      end

      def pid
        PID
      end

      def getpgrp
        @pgrp || PID
      end

      def kill(*arguments)
        @calls << [:kill, *arguments]
        raise(@kill_error) if @kill_error

        ended(arguments.last)
      end

      def clock_gettime(*)
        @now += @seconds_a_look_takes
      end

      def exit!(code)
        @calls << [:exit!, code]
      end

      def wait2(pid, *flags)
        @calls << [:wait2, pid, *flags]
        [pid, Exit.new(nil, 0)]
      end

      private def ended(target)
        return unless target.is_a?(Integer) && target.negative?
        raise(Errno::ESRCH) if @ended_groups.include?(target)

        @ended_groups << target
        nil
      end
    end

    # A FakeProcess whose first +reached+ kills reach their target, and whose
    # later kills each raise +error+, as the kills of a group do once nothing
    # in it runs.
    class Reaching < FakeProcess
      def initialize(reached, error, pgrp: nil)
        super(pgrp:)
        @reached = reached
        @error = error
      end

      def kill(*arguments)
        @calls << [:kill, *arguments]
        @reached -= 1
        raise(@error) if @reached.negative?
      end
    end

    # A FakeProcess whose waits for FakeProcess::PID give, in turn, the
    # +answers+: nil for a process that still runs, or an error to raise, such
    # as Errno::ECHILD for a process that Ruby no longer has. Once they run
    # out, the process has ended with status 0. A keeper's wait answers as
    # FakeProcess's does.
    class Answering < FakeProcess
      def initialize(*answers)
        super()
        @answers = answers
      end

      def wait2(pid, *flags)
        return super if pid != PID || @answers.empty?

        @calls << [:wait2, pid, *flags]
        answer = @answers.shift
        raise(answer) if answer
      end
    end

    # Spawns nothing, and raises the error that a missing project root makes.
    class RefusingProcess
      def spawn(*)
        raise(Errno::ENOENT, "the project's root")
      end
    end

    # A launch that starts nothing and hands the run the process +child+, the
    # pipe +output+, and the time limit +timer+, as if it had started the
    # process: where each test of a fresh run whose process runs starts from.
    class HeldLaunch
      def initialize(child, output, timer)
        @child = child
        @output = output
        @timer = timer
      end

      def call(folder, _slotted, _recipe)
        Orchestrator::Isolation::FreshRun::Running.new(folder, @child, @output, @timer)
      end
    end

    # The processes that one test started, which end when the test ends,
    # however it ends: a stand-in that waits for the code under test to end it
    # would otherwise stay running when an assertion fails first.
    class Started
      def initialize
        @children = Queue.new
      end

      # A process that the code under test starts in a group, with +pgroup+,
      # is in that group's reach. Any other starts in a group that a keeper of
      # the test's leads.
      def spawn(*arguments, **options)
        group = SharedKernel::Generic::Processes::KeptGroup.new({}) unless options.key?(:pgroup)
        pid = Process.spawn(*LockedGems.unbundled(arguments), **group&.spawn_options, **options)
        @children << [pid, group]
        # On Windows the group is a job, which the process joins only now.
        group&.adopt(pid)
        pid
      rescue
        group&.kill_rest
        raise
      end

      def end_all
        @children.size.times { end_one(*@children.pop) }
      end

      private def end_one(pid, group)
        return group&.kill_rest if Process.wait(pid, Process::WNOHANG)

        group&.kill
        # The process itself as well, in case its job refused to take it.
        kill(pid)
        Process.wait(pid)
        group&.release
      rescue Errno::ECHILD
        # The code under test reaped the process. The group's ID is still the
        # group's, because the group keeps it.
        group&.kill_rest
      end

      private def kill(pid)
        Process.kill(:KILL, pid)
      rescue SystemCallError
        # The group's kill has ended it.
        nil
      end
    end

    # The call of a FakeProcess that spawned the process itself, after its
    # group's keeper's.
    def own_spawn(process)
      process.calls.find { |call| call.first == :spawn && call[1] != :keeper }
    end

    # The options that put a process in the group that FakeProcess::KEEPER
    # leads, or, on Windows, in a group of its own.
    def in_kept_group
      SharedKernel::Generic::Processes::ProcessGroup::SYSTEM.spawn_options(FakeProcess::KEEPER)
    end

    # FakeProcess::PID, as started in a group of this system's, whose keeper
    # starts first where the system has groups.
    def fake_child(process = FakeProcess.new)
      SharedKernel::Generic::Processes::ChildProcess.started({}, stand_in_host(process)) { FakeProcess::PID }
    end

    def before_setup
      super
      @started = Started.new
    end

    def after_teardown
      @started.end_all
      super
    end

    def start_process(*, **)
      @started.spawn(*, **)
    end

    def end_process(pid)
      Process.kill(:KILL, pid)
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end

    def scripted(script)
      reader, writer = IO.pipe
      # Binary, because Ruby on Windows writes each LF to a pipe as CRLF.
      pid = start_process(*LeanRuby::COMMAND, "-e", "$stdout.binmode; #{script}", out: writer)
      writer.close
      [pid, reader]
    end

    # A process that writes what +script+ writes to the pipe it returns, held
    # as the code under test holds one, in a group of this system's, with
    # +input+ as its standard input when given.
    def scripted_child(script, input: nil)
      reader, writer = IO.pipe
      streams = { out: writer, **(input ? { in: input } : {}) }
      child = SharedKernel::Generic::Processes::ChildProcess.started({}) do |group|
        start_process(*LeanRuby::COMMAND, "-e", "$stdout.binmode; #{script}", **streams, **group.spawn_options)
      end
      writer.close
      [child, reader]
    end

    # A scripted_child whose process waits for a line on its standard input
    # before it runs +script+, as a project process waits before it loads the
    # project's code, and gets the line once the code under test holds it. On
    # Windows a process runs a moment before its job takes it, and whatever it
    # starts in that moment ends only with the orchestrator.
    def released_child(script)
      input, release = IO.pipe
      child, reader = scripted_child("$stdin.gets; #{script}", input:)
      send_release(input, release)
      [child, reader]
    end

    # Closes the +input+ end of a release pipe, now that the child has it, and
    # writes the line down its +release+ end.
    def send_release(input, release)
      input.close
      release.puts
      release.close
    end

    def running_fresh(folder, child, timer, output: ended_output, &landing)
      landing ||= -> (_messages, _ending) {}
      Orchestrator::Isolation::FreshRun.new(sample_run(7, static: true), folder, 0, &landing).tap do |fresh|
        fresh.launch(HeldLaunch.new(child, output, timer), nil)
      end
    end

    def ended_output
      reader, writer = IO.pipe
      writer.close
      SharedKernel::Generic::Processes::OutputPipe.new(reader)
    end

    def sample_poka_yoke(name = "test_value", file: "test/sample_test.rb")
      SharedKernel::Verification::PokaYoke.new(id: "SampleTest##{name}", name:, file:, location: nil)
    end

    def sample_result(status, name = "test_value", failure_message: nil)
      poka_yoke = sample_poka_yoke(name)
      SharedKernel::Verification::PokaYokeResult.new(poka_yoke:, status:, failure_message:, duration_ms: 0.5)
    end

    def sample_run(
      id = 7, static: false, poka_yoke_ids: [sample_poka_yoke.id], controls: poka_yoke_ids, timeout_ms: 5000
    )
      red_rabbit = SharedKernel::Verification::RedRabbit.new(
        id:, file: "lib/sample.rb", construct_name: "Case", start_offset: 0, end_offset: 4, replacement: "false"
      )
      SharedKernel::Verification::RedRabbitTest.new(red_rabbit:, static:, poka_yoke_ids:, controls:, timeout_ms:)
    end

    # Starts a process that waits, in place of the project's or the parent,
    # and notes its ID.
    class Waiting
      attr_reader :pid

      def initialize(poka_yoke)
        @poka_yoke = poka_yoke
      end

      def spawn(*arguments)
        # A group's keeper starts for real, as PokaYokeMutation::SharedKernel::Generic::Processes::ChildProcess
        # starts one, and the process joins its group, so the kills of the code
        # under test reach it.
        return Process.spawn(*arguments) if IsolationStandIns.keeper?(arguments)

        @pid = @poka_yoke.start_process(*LeanRuby::COMMAND, "-e", "sleep", **arguments.last.slice(:pgroup))
      end

      def kill(*)
        Process.kill(*)
      end

      def wait2(*)
        Process.wait2(*)
      end
    end

    # A Waiting process with an Interrupt for the launching thread as `spawn`
    # returns, as Ctrl-C makes one.
    class Interrupted < Waiting
      def spawn(*arguments)
        pid = super
        Thread.current.raise(Interrupt) unless IsolationStandIns.keeper?(arguments)
        pid
      end
    end
  end

  # IsolationStandIns for a test class whose tests run in parallel: each test
  # builds the stand-ins in its own object, so no two tests share one.
  module ::ParallelIsolationStandIns
    include IsolationStandIns

    def self.included(test_class)
      test_class.parallelize_me!
    end
  end
end
