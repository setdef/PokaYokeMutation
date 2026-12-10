# frozen_string_literal: true

require_relative("../../../../fixtures/pym_paths")
require_relative("../../../../support/locked_gems")
require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/lifeline"
require "rbconfig"

module PokaYokeMutation
  # The pipe whose end a process's keepers watch: it ends when the process
  # that opened it ends, and only then. A stand-in for Process gives the
  # process ID, so the tests in this process run on every system.
  class LifelineTest < Minitest::Test
    parallelize_me!

    FORKS = Process.respond_to?(:fork)

    # The program of a process that hands a watcher the end to watch, starts a
    # child that runs on, says the child's ID, and ends. The watcher holds the
    # program's standard output until the lifeline ends. A child that forks
    # inherits what the process holds, so where the system has fork the
    # child is forked, and the lifeline ends only if the process let go of its
    # write end in the child. Where it has none, no child inherits the
    # descriptor, and the child is started by a spawn.
    HELD = <<~RUBY.freeze
      require "pym/shared_kernel/generic/processes/lifeline"
      module PokaYokeMutation
        lifeline = SharedKernel::Generic::Processes::Lifeline.new
        lean = #{LeanRuby::COMMAND.inspect}
        Process.spawn(*lean, "-e", "$stdin.read", in: lifeline.end_to_watch, out: $stdout)
        child = if #{FORKS}
          # Reopening puts the null device in place of the pipe, as a close of
          # a standard stream does not.
          fork { $stdout.reopen(File::NULL); sleep(60) }
        else
          Process.spawn(*lean, "-e", "sleep(60)", in: File::NULL, out: File::NULL)
        end
        $stdout.puts(child)
        $stdout.flush
        exit!(0)
      end
    RUBY

    PROGRAM = [*PymPaths::LEAN_RUBY, "-e", HELD].freeze
    private_constant(:FORKS, :HELD, :PROGRAM)

    # A process whose ID the test sets, as a fork changes it.
    class Pids
      attr_accessor :pid

      def initialize(pid)
        @pid = pid
      end
    end
    private_constant(:Pids)

    def test_a_process_watches_one_end_for_as_long_as_it_lives
      lifeline = SharedKernel::Generic::Processes::Lifeline.new(Pids.new(7))
      watched = lifeline.end_to_watch

      assert_same(watched, lifeline.end_to_watch)
      refute(watched.wait_readable(0), "The lifeline ended while its process lives.")
    end

    def test_a_forked_child_watches_an_end_of_its_own_and_closes_the_one_it_inherited
      process = Pids.new(7)
      lifeline = SharedKernel::Generic::Processes::Lifeline.new(process)
      inherited = lifeline.end_to_watch
      process.pid = 8

      refute_same(inherited, lifeline.end_to_watch)
      assert_predicate(inherited, :closed?)
    end

    def test_the_end_comes_when_the_process_ends_even_while_a_child_it_started_runs_on
      assert_equal("", read_once_its_process_ended, "The lifeline outlived its process.")
    end

    private def read_once_its_process_ended
      reader, writer = IO.pipe
      holder = Process.spawn(LockedGems.environment, *PROGRAM, out: writer)
      writer.close
      child = Integer(reader.gets)
      Process.wait(holder)
      reader.wait_readable(20)&.read
    ensure
      end_child(child)
      reader&.close
    end

    private def end_child(pid)
      Process.kill(:KILL, pid) if pid
    rescue Errno::ESRCH
      nil
    end
  end
end
