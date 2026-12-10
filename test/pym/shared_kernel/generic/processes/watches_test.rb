# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require_relative("../../../../support/watch_stand_ins")
require "pym/project_process/child_watch"
require "pym/shared_kernel/generic/processes/output_pipe"
require "pym/shared_kernel/generic/processes/watches"

module PokaYokeMutation
  # How one thread watches many processes: their pipes, their lines, their
  # ends, and their time limits. Time is the test's own: a clock that moves only
  # when the test moves it, and stand-ins for the processes and their pipes, so
  # no test waits on the wall clock. [WatchesProcessesTest] runs real processes.
  class WatchesTest < Minitest::Test
    include IsolationStandIns
    include WatchStandIns

    parallelize_me!

    # The line a run's process writes as its first test starts, which starts
    # the run's time limit.
    STARTED = %({"started":{}}\n)
    private_constant(:STARTED)

    def watching(processes, timeout_ms: 30_000)
      SharedKernel::Generic::Processes::Watches.new.tap do |set|
        processes.each { |subject, made| set.add(watch(subject, made, timeout_ms)) }
      end
    end

    def started(timeouts, io = IO)
      processes = timeouts.to_h { |subject, _| [subject, scripted_process] }
      set = SharedKernel::Generic::Processes::Watches.new(io)
      timeouts.each { |subject, timeout_ms| set.add(watch(subject, processes[subject], timeout_ms)) }
      processes.each_value { |made| made.write(STARTED) }
      waited(set)
      [set, processes]
    end

    def watch(subject, made, timeout_ms)
      timer = SharedKernel::Generic::Processes::Timer.new(timeout_ms, clock:)
      ProjectProcess::ChildWatch.new(subject, made, made.reader, timer, ended_errors) { |line| lines[subject] << line }
    end

    def lines
      @lines ||= Hash.new { |hash, key| hash[key] = [] }
    end

    def alone(subject, made)
      watched = watch(subject, made, 30_000)
      made.write(STARTED)
      [SharedKernel::Generic::Processes::Watches.new.tap { |set| set.add(watched) }, watched]
    end

    def waited(set)
      _, ended = set.wait([])
      [lines, ended.to_h].tap { @lines = nil }
    end

    def test_each_line_comes_with_its_subject
      first = scripted_process
      second = scripted_process
      set = watching({ first:, second: })
      # A line arrives in pieces, so the start of one waits for its end.
      first.write("one\ntw")
      second.write("three\n")
      lines, = waited(set)
      first.write("o\n")
      rest, = waited(set)

      assert_equal({ first: %W[one\n two\n], second: ["three\n"] }, lines.merge(rest) { |_, was, now| was + now })
    end

    def test_a_process_past_its_time_is_timed_out
      set, processes = started(slow: 300)
      clock.advance(0.3)
      ending = waited(set).last[:slow]

      assert_equal([true, 300.0, true], [ending.timed_out, ending.duration_ms.round(3), processes[:slow].killed?])
    end

    def test_a_process_inside_its_time_is_not_ended
      set, = started(slow: 300)
      clock.advance(0.299)

      assert_empty(waited(set).last)
    end

    def test_the_process_whose_time_ends_first_ends_first
      selects = Selects.new
      set, = started({ short: 300, long: 3000 }, selects)
      clock.advance(0.3)
      _, ended = waited(set)

      # The wait lasts until the first time limit, not the last, so a process
      # past its limit isn't left running until the others are past theirs.
      assert_equal([[:short], 0.0], [ended.keys, selects.timeouts.last])
    end

    def test_a_process_whose_pipe_another_holds_ends_at_the_next_wait_without_timing_out
      # As when a process that the run's tests started holds the pipe, which
      # then stays open until that process ends.
      parent = scripted_process
      set = watching({ parent: }, timeout_ms: 300)
      parent.write("#{STARTED}done\n")
      parent.finish(holding: true)
      lines, endings = waited(set)
      ending = endings[:parent]

      assert_equal([[STARTED, "done\n"], 0, false], [lines[:parent], ending&.exit_status, ending&.timed_out])
    end

    def test_a_time_limit_starts_with_the_first_poka_yoke
      # The limit is shorter than the wait before the first test, as a
      # process's start can be.
      late = scripted_process
      set = watching({ late: }, timeout_ms: 300)
      clock.advance(5.0)
      late.write(STARTED)

      assert_empty(waited(set).last)
      late.finish
      _, endings = waited(set)

      assert_equal([0, false], [endings[:late].exit_status, endings[:late].timed_out])
    end

    def test_a_process_whose_pipe_ended_before_it_is_looked_at_again_soon_and_ends_without_timing_out
      # As a process that reopens its standard output does.
      moved = scripted_process
      set, watched = alone(:moved, moved)
      moved.move_output
      # One wait reads the line, and the next the end of the pipe.
      2.times { waited(set) }
      soon = watched.wake_in
      moved.finish
      ending = waited(set).last[:moved]

      poll = SharedKernel::Generic::Processes::Timer::POLL_SECONDS

      assert_equal([poll, 0, false], [soon, ending.exit_status, ending.timed_out])
    end

    def test_an_input_that_can_be_read_comes_back
      reader, writer = IO.pipe
      writer.write("run\n")

      assert_equal([[reader], []], SharedKernel::Generic::Processes::Watches.new.wait([reader]))
    ensure
      [reader, writer].each { |io| io&.close }
    end
  end
end
