# frozen_string_literal: true

require_relative("../../../../fixtures/lean_ruby")
require_relative("../../../../support/child_processes")
require_relative("../../../../test_helper")
require "pym/orchestrator/process_control/read_deadline"
require "pym/orchestrator/reporters/live_log/reaper"

module PokaYokeMutation
  # Checks how a child process that the run started ends.
  class LiveLogReaperTest < Minitest::Test
    parallelize_me!

    include ChildProcesses

    Reaper = Orchestrator::Reporters::LiveLog::Reaper
    private_constant(:Reaper)

    def child(script)
      Process.spawn(*LeanRuby::COMMAND, "-e", script)
    end

    def test_it_waits_for_a_process_that_ends_within_the_time_and_reaps_it
      pid = child("exit")

      assert_nil(Reaper.new(pid).within(Orchestrator::ProcessControl::ReadDeadline.new(30.0)))
      refute(running?(pid))
    end

    def test_it_kills_a_process_that_has_not_ended_when_the_time_is_over
      pid = child("sleep")
      Reaper.new(pid).within(Orchestrator::ProcessControl::ReadDeadline.new(0.0))

      refute(running?(pid))
    end

    def test_it_kills_a_process_that_outlasts_the_time
      pid = child("sleep")
      Reaper.new(pid).within(Orchestrator::ProcessControl::ReadDeadline.new(0.2))

      refute(running?(pid))
    end

    def test_it_finds_nothing_to_kill_in_a_process_that_was_reaped_already
      pid = child("exit")
      Process.wait(pid)

      assert_nil(Reaper.new(pid).kill)
    end
  end
end
