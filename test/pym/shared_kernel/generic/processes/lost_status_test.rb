# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/messages"
require "pym/orchestrator/verdict"
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/ending"
require "pym/shared_kernel/generic/processes/kept_group"
require "pym/shared_kernel/generic/processes/process_group"
require "pym/shared_kernel/generic/processes/timer"
require "pym/shared_kernel/protocol/run_messages/exited"

module PokaYokeMutation
  # What happens to a process that Ruby no longer has. Ruby on Windows frees
  # its record of a process without the process's status when an interrupt
  # reaches a wait for the process as the process ends, and from then on
  # answers every wait for it with ECHILD. A stop goes on as for an ended
  # process, and a run gets a status that says Ruby lost the process's, never
  # a guessed one.
  class LostStatusTest < Minitest::Test
    Timer = SharedKernel::Generic::Processes::Timer
    Ending = SharedKernel::Generic::Processes::Ending
    Exited = SharedKernel::Protocol::RunMessages::Exited
    private_constant(:Timer, :Ending, :Exited)

    parallelize_me!

    include IsolationStandIns

    def lost_child(*answers)
      fake_child(Answering.new(*answers))
    end

    def test_a_process_that_ruby_no_longer_has_has_ended_with_a_status_that_ruby_lost
      child = lost_child(Errno::ECHILD)
      running = child.running?

      assert_equal([false, true, nil, nil], [running, child.reaped?, child.status.exitstatus, child.status.termsig])
    end

    def test_the_status_of_a_process_that_ruby_no_longer_has_is_one_that_ruby_lost
      child = lost_child(Errno::ECHILD)

      assert_equal([nil, nil, true], [child.status.exitstatus, child.status.termsig, child.reaped?])
    end

    def test_stopping_a_process_that_ruby_no_longer_has_kills_only_what_it_left_in_its_group
      process = Answering.new(Errno::ECHILD)
      fake_child(process).stop

      assert_equal([*keeping, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed], process.calls)
    end

    def test_ending_a_process_whose_status_ruby_loses_after_the_kill_goes_on_to_reap_the_groups_keeper
      process = Answering.new(nil, Errno::ECHILD)
      child = fake_child(process)
      child.end_now
      looked = [:wait2, FakeProcess::PID, Process::WNOHANG]

      assert_equal([*keeping, looked, *killing, [:wait2, FakeProcess::PID], *keeper_reaped], process.calls)
      assert_nil(child.status.exitstatus)
    end

    # Ruby on Windows answers a wait without waiting with EINTR when an
    # interrupt reaches it, and then may or may not still have the process.
    def test_a_look_that_an_interrupt_reaches_asks_again
      asks = [[Errno::EINTR], [Errno::EINTR, Errno::ECHILD]].map do |answers|
        child = lost_child(*answers)
        child.reap
        [child.reaped?, child.status.exitstatus]
      end

      assert_equal([[true, 0], [true, nil]], asks)
    end

    # A project's code in the parent that forks can reap a keeper before the
    # group is released.
    def test_releasing_a_group_whose_keeper_ruby_no_longer_has_goes_on
      process = KeeperGone.new
      group = SharedKernel::Generic::Processes::KeptGroup.new({}, process, SharedKernel::Generic::Processes::ProcessGroup::Grouped)
      group.kill_rest

      assert_equal(
        [%i[spawn keeper], [:kill, :KILL, -FakeProcess::KEEPER], [:wait2, FakeProcess::KEEPER]],
        process.calls
      )
    end

    # A FakeProcess with no keeper left to reap.
    class KeeperGone < FakeProcess
      def wait2(pid, *flags)
        super
        raise(Errno::ECHILD)
      end
    end
    private_constant(:KeeperGone)

    def test_an_ending_with_neither_an_exit_status_nor_a_signal_says_ruby_lost_its_status_and_crosses_a_pipe
      lost = SharedKernel::Generic::Processes::ChildProcess::LostStatus
      ending = Ending.of(lost, timed_out: false, duration_ms: 1.5)

      assert_equal(["ended, and Ruby lost its status", false], [ending.description, ending.clean?])
      assert_equal(ending, Exited.from_json(Exited.of(ending).to_json).ending)
    end

    def test_an_ending_is_lost_only_with_neither_a_status_nor_a_signal_nor_a_time_limit_that_passed
      endings = [[nil, nil, false], [0, nil, false], [nil, "KILL", false], [nil, nil, true]].map do |*status, timed_out|
        Ending.new(*status, timed_out, 1.5, "").lost?
      end

      assert_equal([true, false, false, false], endings)
    end

    def test_a_run_whose_process_ruby_no_longer_has_lands_untimed_with_a_status_that_ruby_lost
      folder = Orchestrator::Isolation::FreshFolder.made
      landed = []
      run = running_fresh(folder, lost_child(Errno::ECHILD), Timer.new(30_000)) do |_, ending|
        landed << ending
      end
      run.finish

      assert_equal([false, nil, nil], landed.first.to_h.values_at(:timed_out, :exit_status, :signal))
    ensure
      folder&.remove
    end

    def judged(*said)
      objects = said.map { |value| value.is_a?(SharedKernel::Verification::PokaYoke) ? { started: value.as_json } : { finished: value.as_json } }
      read = [*objects, { ended: true }].map { |object| JSON.parse(JSON.generate(object)) }
      messages = Orchestrator::Isolation::Messages.new(read)
      lost = Ending.new(exit_status: nil, signal: nil, timed_out: false, duration_ms: 2.5, errors: "")
      Orchestrator::Verdict.new(sample_run, messages, lost).result
    end

    def test_a_run_whose_status_ruby_lost_is_a_runtime_error_that_says_so_unless_a_poka_yoke_failed
      passed = judged(sample_poka_yoke, sample_result("passed"))
      failed = judged(sample_poka_yoke, sample_result("failed", failure_message: "Expected 90"))

      lost = "The red rabbit test's process ended, and Ruby lost its status after 1 of the red rabbit's 1 controls " \
        "finished."

      assert_equal(["RuntimeError", lost], [passed.status, passed.status_reason])
      assert_equal("Rejected", failed.status)
    end
  end
end
