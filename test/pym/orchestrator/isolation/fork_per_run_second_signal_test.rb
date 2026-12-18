# frozen_string_literal: true

require_relative("../../../fixtures/lean_ruby")
require_relative("../../../support/locked_gems")
require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation"
require "pym/orchestrator/test_runner_advice"
require "tmpdir"

module PokaYokeMutation
  # What a second signal, such as a second Ctrl-C, leaves running when it
  # arrives while the adapter that forks stops: the parent and its group end
  # wherever in the stop the signal arrives, and a signal ends the wait for the
  # parent at once. The parent is a process that never reads its runs, as a
  # parent still loading the tests doesn't, so only the kill of its group ends
  # it. Ruby turns a signal into the exception that Thread#raise sends the main
  # thread, so the test raises Interrupt that way at each line of the stop in
  # turn. The parent is a process that sleeps, so it runs on every system. Where
  # the system has process groups, the parent is in the group that a keeper
  # leads, with a second process, and both end; where it has none, only the
  # parent can end.
  class ForkPerRunSecondSignalTest < Minitest::Test
    parallelize_me!

    # The files of the stop of the adapter that forks.
    STOP_FILES = %w[fork_per_run flights parent_process parent_end].to_h do |name|
      [File.expand_path("../../../../lib/pym/orchestrator/isolation/#{name}.rb", __dir__), true]
    end
    GRACE_SECONDS = 20
    # How long a stop may go on after the signal: far more than a stop that a
    # signal ends takes, and less than the grace, which a stop that the signal
    # doesn't end would wait out.
    STOPPED_SECONDS = GRACE_SECONDS / 2
    # How long a process that was sent KILL may take to end.
    ENDED_SECONDS = 30
    # The parent's grace in the stop that no signal interrupts, which tells the
    # lines before the end of the grace from the lines after it.
    SORTING_SECONDS = 0.25
    # A process that sleeps, which every system can start, and which sets up no
    # bundle: it needs no gem, and each start of a Ruby that sets one up took
    # seconds on a busy Windows machine.
    SLEEP = [LockedGems.environment([]), *LeanRuby::COMMAND, "-e", "sleep(60)"].freeze
    private_constant(:STOP_FILES, :GRACE_SECONDS, :STOPPED_SECONDS, :ENDED_SECONDS, :SORTING_SECONDS, :SLEEP)

    # Starts a parent that says it is ready and then reads nothing, in the
    # group of a keeper where the system has groups, with a second process in
    # that group, as a process that the project's code started would be.
    class StuckLaunch
      attr_reader :pids

      def initialize(grace)
        @grace = grace
        @pids = []
      end

      def call(_recipe, _reuse)
        input, commands = IO.pipe
        results, output = IO.pipe
        output.puts(JSON.generate({ ready: true }))
        child = SharedKernel::Generic::Processes::ChildProcess.started({}) { |group| spawn(input, output, group) }
        [input, output].each(&:close)
        pipes = Orchestrator::Isolation::ParentPipes.new(commands:, results:)
        Orchestrator::Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir("pym-fork-"), @grace)
      end

      private def spawn(input, output, group)
        parent = Process.spawn(*SLEEP, in: input, out: output, **group.spawn_options)
        @pids << parent
        # A second member of the group, where the system has groups.
        if group.spawn_options.key?(:pgroup)
          @pids << Process.spawn(*SLEEP, in: File::NULL, out: output, pgroup: group.id)
        end
        parent
      end
    end
    private_constant(:StuckLaunch)

    # A second signal at the +line+th line that it hears of, which notes where
    # that line is and when the signal came.
    class SignalAt
      attr_reader :where, :signaled

      def initialize(line)
        @line = line
        @seen = 0
      end

      def call(point)
        return unless (@seen += 1) == @line

        @where = "#{File.basename(point.path)}:#{point.lineno}"
        @signaled = SharedKernel::Generic::Processes::Timer.now
        Thread.current.raise(Interrupt)
      end
    end
    private_constant(:SignalAt)

    def test_a_second_signal_anywhere_in_the_stop_ends_the_parent_and_its_group_at_once
      # The stop's first line comes before the stop can defer anything, as a
      # signal before the call to stop does.
      left = lines_of_a_stop.each.with_index(1).drop(1).filter_map do |in_grace, line|
        left_by_a_signal_at(line, in_grace ? GRACE_SECONDS : 0)
      end

      assert_empty(left, "A signal at each of these lines left the parent or its group running, or the stop waiting.")
    end

    private def lines_of_a_stop
      lines = []
      stopping(SORTING_SECONDS) do |adapter|
        began = now
        traced(-> (_point) { lines << (now - began < SORTING_SECONDS) }) { adapter.stop }
      end
      lines
    end

    private def left_by_a_signal_at(line, grace)
      signal = SignalAt.new(line)
      stopping(grace) do |adapter, pids|
        assert_raises(Interrupt) { traced(signal) { adapter.stop } }
        signal.where unless now - signal.signaled < STOPPED_SECONDS && pids.all? { |pid| ended?(pid) }
      end
    end

    private def stopping(grace)
      launch = StuckLaunch.new(grace)
      adapter = Orchestrator::Isolation::ForkPerRun.new("/cache", "/project", launch, advice: Orchestrator::TestRunnerAdvice)
      adapter.start(Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest"))
      yield(adapter, launch.pids)
    ensure
      launch&.pids&.each { |pid| end_process(pid) }
    end

    private def traced(hook, &)
      trace = TracePoint.new(:line) { |point| hook.call(point) if STOP_FILES[point.path] }
      trace.enable(&)
    end

    private def ended?(pid)
      deadline = now + ENDED_SECONDS
      until Process.wait(pid, Process::WNOHANG)
        return false if now > deadline

        sleep(0.001)
      end
      true
    rescue Errno::ECHILD
      # The stop reaped it.
      true
    end

    private def end_process(pid)
      Process.kill(:KILL, pid)
      Process.wait(pid)
    rescue Errno::ESRCH, Errno::ECHILD
      nil
    end

    private def now
      SharedKernel::Generic::Processes::Timer.now
    end
  end
end
