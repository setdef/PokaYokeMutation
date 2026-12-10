# frozen_string_literal: true

require_relative("fixtures/lean_ruby")
require_relative("fixtures/polling")
require_relative("support/child_processes")
require_relative("support/child_run")
require_relative("support/throwaway_tests")
require_relative("test_helper")
require "tmpdir"

module PokaYokeMutation
  # Whether a test that runs a child through ChildRun ends at its bound with the
  # child, and what the child started with it. Open3 waits for its child as its
  # block ends, so a child that runs on would hold the test, and the suite, past
  # every bound. The test that runs the child is a class of its own, with a
  # bound of its own, which the suite never runs.
  class ChildRunBoundTest < Minitest::Test
    include ChildProcesses

    parallelize_me!

    # The bound on the test that runs the program, in seconds. It counts from
    # the time that each process that the program starts has said so, so that
    # a computer that is slow to start a process takes nothing from it.
    BOUND = 2
    GROUPS = SharedKernel::Generic::Processes::ProcessGroup
    # How many times the program adds to its file, every 50 ms, which takes it
    # far past the test's bound, though not for good, so that a fault leaves
    # nothing running for ever. A program that added to its file fewer times
    # than this was ended, however long its end took.
    BEATS = 1800
    # Each process that runs the program writes its ID to the file at the
    # path it is given, and then adds a byte to it BEATS times. A grandchild
    # runs the program too, and the child starts on its file once the
    # grandchild has. A process holds a lock on a file of its own while it
    # runs, which every system lets go as the process ends, so a lock that can
    # be taken tells that its process ended: on Windows, signal 0 reaches a
    # process that ended for as long as anything holds it open.
    PROGRAM = format(<<~'RUBY', beats: BEATS, lean: LeanRuby::COMMAND.inspect)
      path, how = ARGV
      trap("INT", "IGNORE") if how == "ignore"
      if how == "grandchild"
        spawn(*%<lean>s, __FILE__, "#{path}.grandchild", "plain")
        sleep(0.05) until File.exist?("#{path}.grandchild")
      end
      lock = File.open("#{path}.lock", "w")
      lock.flock(File::LOCK_EX)
      File.write(path, "#{Process.pid}\n")
      %<beats>d.times do
        File.write(path, ".", mode: "a")
        sleep(0.05)
      end
    RUBY
    # How each way to run a child runs the program.
    RUNS = {
      capture3: -> (command, options) { ChildRun.capture3(*command, **options) },
      capture2e: -> (command, options) { ChildRun.capture2e(*command, **options) },
      popen3: -> (command, options) { ChildRun.popen3(*command, **options) { |_input, output| output.read } },
    }.freeze
    private_constant(:BOUND, :GROUPS, :BEATS, :PROGRAM, :RUNS)

    def test_a_child_that_runs_past_the_bound_of_capture3_ends_with_its_test
      [GROUPS::SYSTEM, GROUPS::Single].uniq.each do |groups|
        assert_ended(:capture3, groups:)
      end
    end

    def test_a_child_that_runs_past_the_bound_of_capture2e_ends_with_its_test
      assert_ended(:capture2e)
    end

    def test_a_child_that_runs_past_the_bound_of_popen3_ends_with_its_test
      assert_ended(:popen3)
    end

    def test_a_child_that_ignores_the_interrupt_is_killed_after_its_grace
      assert_ended(:capture3, "ignore", grace: 0.2)
    end

    def test_what_the_child_started_ends_with_it
      Dir.mktmpdir do |folder|
        _errors, files = bounded(folder, :capture3, "grandchild")
        ended = files.map { |file| ended?(file) }
        end_left(files.last) unless ended.last

        assert_operator(beats(files.first), :<, BEATS)
        assert_equal([true, true], ended)
      end
    end

    private def assert_ended(how, what = "plain", **)
      Dir.mktmpdir do |folder|
        errors, files = bounded(folder, how, what, **)

        assert_equal(["The test ran past its bound of #{BOUND} seconds."], errors)
        assert_operator(beats(files.first), :<, BEATS)
        assert(ended?(files.first), "The child outlived its test.")
      end
    end

    private def bounded(folder, how, what, **)
      path = File.join(folder, "beats")
      files = (what == "grandchild") ? [path, "#{path}.grandchild"] : [path]
      test = bounded_class([*LeanRuby::COMMAND, program_in(folder), path, what], RUNS[how], files, **)
      errors = ThrowawayTests.errors_of(test, "test_runs_the_program")
      [errors, started(files, errors)]
    end

    private def started(files, errors)
      assert(made?(files), "The program never started: #{errors.inspect}")
      files
    end

    private def made?(files)
      files.all? { |file| File.exist?(file) }
    end

    private def program_in(folder)
      File.join(folder, "program.rb").tap { |program| File.write(program, PROGRAM) }
    end

    private def beats(file)
      File.read(file).lines.last.count(".")
    end

    private def bounded_class(command, run, files, **options)
      begins = -> { made?(files) }
      ThrowawayTests.bounded(BOUND, :test_runs_the_program, begins:) { run.call(command, options) }
    end

    private def ended?(file)
      Polling.within?(30) { ended_by_lock?(file) }
    end

    # Kills the grandchild that adds to +file+, which the test has just seen
    # running, so that the test leaves nothing running when it fails.
    private def end_left(file)
      Process.kill(:KILL, Integer(File.foreach(file).first))
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end
  end
end
