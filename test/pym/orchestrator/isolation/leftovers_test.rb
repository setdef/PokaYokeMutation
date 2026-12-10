# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require_relative("../../../support/watch_stand_ins")
require "pym/orchestrator/isolation/fresh_run"
require "pym/orchestrator/isolation/messages"
require "pym/project_process/child_watch"
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/output_pipe"

module PokaYokeMutation
  # What the orchestrator and the fork parent do with a process that has ended:
  # they end what it left running in its group, and the parent takes the lines
  # still in its pipe. A stand-in for Process records the kills, so the tests
  # run the same on every system.
  class LeftoversTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns
    include WatchStandIns

    # What a run's folder is to a fresh process, when the process wrote
    # nothing.
    class Folder
      def messages
        Orchestrator::Isolation::Messages.new([])
      end

      def errors
        ""
      end

      def remove
        nil
      end
    end
    private_constant(:Folder)

    def test_a_watch_ends_what_its_ended_process_left_in_its_group
      process = FakeProcess.new
      reader, writer = IO.pipe
      writer.close
      child = fake_child(process)
      ProjectProcess::ChildWatch.new(:one, child, reader, SharedKernel::Generic::Processes::Timer.new(30_000), ended_errors) { nil }
        .finish

      assert_equal([*keeping, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed], process.calls)
    end

    def test_a_watch_takes_the_lines_still_in_the_pipe_when_its_process_has_ended
      reader, writer = IO.pipe
      writer.write("last\n")
      writer.close
      child = fake_child
      lines = []
      watch = ProjectProcess::ChildWatch.new(:one, child, reader, SharedKernel::Generic::Processes::Timer.new(30_000), ended_errors) { |line| lines << line }
      watch.finish

      assert_equal(["last\n"], lines)
    end

    def test_stopping_a_fresh_run_whose_process_has_ended_ends_what_it_left_running_in_its_group
      process = FakeProcess.new
      child = fake_child(process)
      running_fresh(Folder.new, child, SharedKernel::Generic::Processes::Timer.new(30_000)).stop

      assert_equal([*keeping, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed], process.calls)
    end

    def test_a_fresh_run_ends_what_its_ended_process_left_in_its_group
      process = FakeProcess.new
      child = fake_child(process)
      endings = []
      fresh = running_fresh(Folder.new, child, SharedKernel::Generic::Processes::Timer.new(30_000)) { |_, ending| endings << ending }
      fresh.finish

      reaping = [:wait2, FakeProcess::PID, Process::WNOHANG]

      assert_equal([[0], [*keeping, reaping, *rest_killed]], [endings.map(&:exit_status), process.calls])
    end
  end
end
