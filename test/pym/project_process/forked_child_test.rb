# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/forking"
require "pym/project_process/run_report"
require "stringio"

module PokaYokeMutation
  # What a forked child does right after the fork, with stand-ins for what
  # would fork, change its streams, run its run, and end the process, so it
  # runs in this process on every system.
  class ForkedChildTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns
    include ProjectSideStandIns

    # Refuses to change the streams, as a file the child can't open does.
    class Refusing
      def call(_name)
        raise(Errno::EACCES, "the child's output file")
      end
    end

    # Refuses every setpgid, and has the child in its group only from its
    # second look on, as macOS does while the parent's call for the child runs.
    class LateJoiner < FakeProcess
      def initialize
        super(setpgid_error: Errno::EPERM)
        @looks = 0
      end

      def getpgrp
        @looks += 1
        (@looks > 1) ? KEEPER : 1
      end
    end

    def forked_child(streams, process)
      writer = StringIO.new
      work = Calls.new
      start = ProjectProcess::ChildStart.new(work:, writer:, errors: :errors, group: FakeProcess::KEEPER)
      ProjectProcess::ForkedChild.new(streams, process).call(start)
      [process.calls, writer.string.lines.map { |line| JSON.parse(line) }, work.calls]
    end

    def test_a_forked_child_joins_its_group_changes_its_streams_runs_its_run_and_ends_with_exit
      streams = Calls.new
      calls, lines, ran = forked_child(streams, FakeProcess.new)

      assert_equal([[:setpgid, 0, FakeProcess::KEEPER], [:exit!, 0]], calls)
      assert_equal([[:errors]], streams.calls)
      assert_equal([1, ["ended"]], [ran.size, lines.map { |line| line.keys.first }])
    end

    # macOS refuses the child's setpgid when the parent's ran at the same
    # moment, though the child is in its group by then.
    def test_a_forked_child_in_its_group_when_its_setpgid_is_refused_runs_its_run
      calls, _, ran = forked_child(Calls.new, FakeProcess.new(setpgid_error: Errno::EPERM, pgrp: FakeProcess::KEEPER))

      assert_equal([[:setpgid, 0, FakeProcess::KEEPER], [:exit!, 0]], calls)
      assert_equal(1, ran.size)
    end

    # On a loaded machine, the parent's call can end a while after macOS
    # refused the child's, and the child then asks again.
    def test_a_forked_child_in_its_group_only_after_its_setpgid_is_refused_runs_its_run
      calls, lines, ran = forked_child(Calls.new, LateJoiner.new)

      assert_equal([*([[:setpgid, 0, FakeProcess::KEEPER]] * 2), [:exit!, 0]], calls)
      assert_equal([1, ["ended"]], [ran.size, lines.map { |line| line.keys.first }])
    end

    def test_a_forked_child_outside_its_group_when_its_setpgid_is_refused_writes_the_error_and_ends_with_exit
      refusing = FakeProcess.new(setpgid_error: Errno::EPERM, pgrp: 1, seconds_a_look_takes: 60)
      calls, lines, ran = forked_child(Calls.new, refusing)

      assert_equal([[:setpgid, 0, FakeProcess::KEEPER], [:exit!, 1]], calls)
      assert_equal([["error"], 0], [lines.map { |line| line.keys.first }, ran.size])
      assert_match(/\AErrno::EPERM: /, lines.first["error"])
    end

    def test_a_forked_child_whose_streams_cannot_change_writes_the_error_and_ends_with_exit
      calls, lines, ran = forked_child(Refusing.new, FakeProcess.new)

      assert_equal([[:setpgid, 0, FakeProcess::KEEPER], [:exit!, 1]], calls)
      assert_equal(0, ran.size)
      assert_match(/\AErrno::EACCES: .*the child's output file/, lines.first["error"])
    end
  end
end
