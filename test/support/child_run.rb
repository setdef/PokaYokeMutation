# frozen_string_literal: true

require_relative("../test_helper")
require "pym/shared_kernel/generic/processes/process_group"
require_relative("heartbeat")
require_relative("locked_gems")
require_relative("memory_folder")
require_relative("run_progress")
require "tempfile"
require "tmpdir"

module PokaYokeMutation
  # Runs a command in a child process and waits for it, as Open3 does, but ends
  # the child when the wait ends before the child does: when a test's bound
  # interrupts the wait, or when the block that popen3 yields to raises. Open3
  # waits for its child as its block ends, so a child that hangs would hold the
  # test past its bound, and the suite with it. A child that finishes, and what
  # it left running, are left as Open3 leaves them.
  #
  # Where the system has process groups, the child leads a group of its own,
  # and the end is INT to the group, then KILL to it once the child has had its
  # grace, so that `pym verify` ends the runs it started, each of which is in a
  # group of its own, before it ends. On Windows the end is taskkill, which
  # ends the child and every process it started that still runs, the way
  # TerminateProcess does, with no console event, because Ruby sends INT there
  # as a console's Ctrl-Break, which reaches the process that sent it as well
  # when the child leads no group of its own. A process that the child started
  # and that still ran would hold the child's folder, so the test's cleanup
  # would fail with EACCES, and that error would take the place of the bound's.
  #
  # A wait that has a RunProgress, as `progress`, has no bound of the test's:
  # the child ends once the progress gives a reason to, and the wait fails with
  # Stalled. A test's bound says how long a busy computer took, and a run's
  # progress says whether the run works.
  #
  # The child's output goes to files rather than pipes, because a process that
  # the child started and that outlives it, as one whose parent has ended may
  # on Windows, would hold a pipe open, and a read of it would wait for that
  # process too.
  module ::ChildRun
    GROUPS = SharedKernel::Generic::Processes::ProcessGroup
    private_constant(:GROUPS)

    # The error of a run that made no progress, or that never ended.
    class Stalled < StandardError
    end

    # A child process that one thread starts, waits for, and ends. A test's
    # bound can interrupt the wait only while it pauses between looks, never
    # while a look reaps the child, so no kill reaches the child's ID once the
    # system has reaped the child and could give the ID to another process.
    class Child
      FIRST_PAUSE = 0.001
      LAST_PAUSE = 0.01
      # How often a wait looks at the progress of the child, which reads the
      # folders that it makes files in.
      LOOK_EVERY = 0.5
      # More than the 10 seconds that `pym verify` gives the parent that forks
      # to end after a signal.
      GRACE = 15
      # The command that ends a child and what it started, where the system
      # has no groups to send a kill to.
      TREE_END = Gem.win_platform? ? %w[taskkill /T /F /PID] : nil
      private_constant(:FIRST_PAUSE, :LAST_PAUSE, :LOOK_EVERY, :TREE_END)
      public_constant(:GRACE)

      # The child's process ID, once it has started.
      attr_reader :pid

      def initialize(groups, grace = GRACE)
        @groups = groups
        @grace = grace
        @pid = nil
        @status = nil
      end

      # Starts +command+, without the bundle's setup (see LockedGems), with the
      # spawn +options+, as this system starts a process, whatever way the
      # child is to end: in a group of its own where
      # the system has groups, and on Windows in one that a console's Ctrl-C
      # doesn't reach. An interrupt waits until the child's ID is known, so
      # that an end_now after it ends the child.
      def start(command, **options)
        Thread.handle_interrupt(Object => :never) do
          @pid = Process.spawn(*LockedGems.unbundled(command), **GROUPS::SYSTEM.spawn_options(true), **options)
        end
        self
      end

      def alive?
        Thread.handle_interrupt(Object => :never) { !status }
      end

      def value(progress = nil)
        pause = FIRST_PAUSE
        looked = now
        Thread.handle_interrupt(Object => :never) do
          until status
            Thread.handle_interrupt(Object => :immediate) { sleep(pause) }
            pause = [pause * 2, LAST_PAUSE].min
            looked = look(progress, looked)
          end
        end
        @status
      end

      def end_now
        Thread.handle_interrupt(Object => :never) do
          next if !@pid || status
          next if !@groups.is_a?(GROUPS::JobHeld) && interrupted

          end_tree if TREE_END
          kill
          @status = Process.wait2(@pid).last
        end
        nil
      end

      # Ends the child and each process it started that still runs. It comes
      # before the reap: Ruby holds the child's handle until then, and Windows
      # gives no other process an ID that an open handle names.
      private def end_tree
        system(*TREE_END, @pid.to_s, out: File::NULL, err: File::NULL)
      end

      # The child's group where the system has groups. On Windows a job holds
      # only the processes that pym starts, and the child leads none, so the
      # child alone.
      private def kill
        return GROUPS.kill(@pid, Process, @groups) unless @groups.is_a?(GROUPS::JobHeld)

        Process.kill(:KILL, @pid)
      rescue Errno::ESRCH
        nil
      end

      private def interrupted
        Process.kill(:INT, @groups.target(@pid))
        deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + @grace
        sleep(LAST_PAUSE) until status || Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
        status
      rescue Errno::ESRCH, Errno::EPERM
        status
      end

      private def look(progress, last)
        return last if !progress || now - last < LOOK_EVERY

        reason = progress.reason
        raise(Stalled, reason) if reason

        now
      end

      private def now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      private def status
        @status ||= Process.wait2(@pid, Process::WNOHANG)&.last
      end
    end

    # The three pipes between the test and the child that popen3 starts.
    class Pipes
      def initialize
        @pipes = Array.new(3) { IO.pipe }
      end

      def child_ends
        (input,), (_, output), (_, errors) = @pipes
        { in: input, out: output, err: errors }
      end

      def test_ends
        (_, input), (output,), (errors,) = @pipes
        [input, output, errors]
      end

      def start(child, command, **)
        child.start(command, **child_ends, **)
        child_ends.each_value(&:close)
      end

      def close
        @pipes.flatten.each { |pipe| pipe.close unless pipe.closed? }
      end
    end

    # What Open3.capture3 gives: what the child wrote to standard output and to
    # standard error, and its status. +groups+ is the system's way to end a
    # process, and +grace+ the seconds between the INT and the KILL, unless a
    # test passes others. With a +progress+ option, a RunProgress that began as
    # the child did, the wait has the bound of the child's progress in place
    # of the test's.
    def self.capture3(*command, stdin_data: "", groups: GROUPS::SYSTEM, grace: Child::GRACE, **options)
      with_files(stdin_data) do |input, output, errors|
        status = waited(command, Child.new(groups, grace), in: input, out: output, err: errors, **options)
        [read(output), read(errors), status]
      end
    end

    # With the progress that the folders make, and that the heartbeat of each
    # Ruby process in the child's tree makes (see Heartbeat). The folder of the
    # heartbeat has a space in its name, so that every run that a test makes
    # shows that the heartbeat loads from such a folder. It is a new folder,
    # unless +beats+ names one that with_beats made, which a test gives the
    # runs that have to load the heartbeat from one path, as the runs of
    # `pym verify --incremental` that reuse what an earlier run stored do.
    def self.capture3_in(root, environment, command, *folders, beats: nil)
      beats_in(beats) { |made| beating(root, environment, command, [*folders, made]) }
    end

    # The same as capture3_in, for a run whose standard output and standard
    # error are one stream, as a terminal shows them (see capture2e).
    def self.capture2e_in(root, environment, command, beats: nil)
      beats_in(beats) { |made| beating(root, environment, command, [made], :capture2e) }
    end

    # Yields +beats+, or a new folder from with_beats when it is nil.
    def self.beats_in(beats, &)
      beats ? yield(beats) : with_beats(&)
    end

    # Yields a new folder for the heartbeat, with a space in its name, and
    # deletes it when the block ends.
    def self.with_beats
      Dir.mktmpdir("pym-heartbeats-", MemoryFolder.path) do |parent|
        beats = File.join(parent, "with spaces")
        Dir.mkdir(beats)
        yield(beats)
      end
    end

    # The command's run, with the heartbeat in the last of +folders+, through
    # +capture+, the name of capture3 or capture2e.
    def self.beating(root, environment, command, folders, capture = :capture3)
      progress = RunProgress.new([root, *folders].compact)
      public_send(capture, heartbeats(environment, folders.last), *command, chdir: root, progress:)
    end

    # The heartbeat's variables, with the Ruby options and the folders that
    # the child gets otherwise (see given) after the heartbeat's.
    def self.heartbeats(environment, folder)
      ours = Heartbeat.variables(folder)
      options, folders = given(environment)
      libraries = [ours["RUBYLIB"], folders].reject { |each| each.to_s.empty? }
      joined = { RUBYOPT: [ours["RUBYOPT"], *options].join(" "), RUBYLIB: libraries.join(File::PATH_SEPARATOR) }
      environment.merge(ours, joined.transform_keys(&:to_s))
    end

    # The Ruby options and the RUBYLIB that +environment+ has. Where it leaves
    # RUBYLIB out, the child gets LockedGems', with the RUBYOPT that goes with
    # it before the environment's.
    def self.given(environment)
      return [[environment["RUBYOPT"]].compact, environment["RUBYLIB"]] if environment.key?("RUBYLIB")

      locked = LockedGems.environment
      [[locked["RUBYOPT"], environment["RUBYOPT"]].compact, locked["RUBYLIB"]]
    end
    private_class_method(:given)

    def self.capture2e(*command, stdin_data: "", groups: GROUPS::SYSTEM, grace: Child::GRACE, **options)
      with_files(stdin_data) do |input, output, _errors|
        status = waited(command, Child.new(groups, grace), in: input, out: output, err: output, **options)
        [read(output), status]
      end
    end

    def self.popen3(*command, groups: GROUPS::SYSTEM, grace: Child::GRACE, **)
      pipes = Pipes.new
      child = Child.new(groups, grace)
      pipes.start(child, command, **)
      yield(*pipes.test_ends, child).tap do
        pipes.close
        child.value
      end
    ensure
      pipes&.close
      child&.end_now
    end

    def self.waited(command, child, progress: nil, **)
      child.start(command, **)
      progress ? TimeBound.unbounded { child.value(progress) } : child.value
    ensure
      child&.end_now
    end

    def self.read(file)
      file.rewind
      file.read
    end

    def self.with_files(stdin_data)
      # Anonymous files, which Windows lets the test close while a process
      # that the child started still holds them.
      anonymous_file do |input|
        anonymous_file do |output|
          anonymous_file do |errors|
            # Byte for byte, as Open3 writes it. On Windows Tempfile reopens an
            # anonymous file in text mode, which writes each newline as CRLF.
            input.binmode
            input.write(stdin_data)
            input.rewind
            yield(input, output, errors)
          end
        end
      end
    end

    # An anonymous file, in the folder that the system keeps in memory where it
    # has one, since closing a file that was never linked to a name waits for
    # the disk when other processes are writing to it.
    def self.anonymous_file(&)
      Tempfile.create("", MemoryFolder.path, anonymous: true, &)
    end

    private_class_method(:waited, :read, :with_files, :anonymous_file, :heartbeats, :beats_in)
  end
end
