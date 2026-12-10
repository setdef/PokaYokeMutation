# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/sweep"

module PokaYokeMutation
  # How a group is killed where a child that a member of the group forks during
  # a kill of the group can escape the kill: until nothing in the group runs,
  # from outside the group, while a member that has ended and that the killer
  # hasn't reaped keeps the group's ID.
  class SweepTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    Sweep = SharedKernel::Generic::Processes::Sweep
    private_constant(:Sweep)

    # macOS answers EPERM for a group whose members have all ended and wait to
    # be reaped, and ESRCH for a group with no member.
    def test_a_sweep_kills_the_group_until_nothing_in_it_runs
      calls = [Errno::EPERM, Errno::ESRCH].map do |error|
        process = Reaching.new(1, error)
        Sweep.kill(-42, process)
        process.calls
      end

      assert_equal([[[:kill, :KILL, -42]] * 2] * 2, calls)
    end

    def test_a_keeper_sweeps_its_own_group_from_outside_it_while_a_child_it_left_there_keeps_the_id
      process = Reaching.new(1, Errno::EPERM, pgrp: 77)
      Sweep.own_group(process)
      kills = [[:kill, :KILL, -77]] * 2

      assert_equal([[:fork], [:setpgid, 0, 0], *kills, [:wait2, FakeProcess::PID]], process.calls)
    end

    # setpgid refuses to make a group whose ID another group still has.
    def test_a_keeper_that_cant_leave_its_group_kills_it_once_from_inside
      process = FakeProcess.new(setpgid_error: Errno::EPERM, pgrp: 77)
      Sweep.own_group(process)

      assert_equal([[:fork], [:setpgid, 0, 0], [:kill, :KILL, 0]], process.calls)
    end
  end
end
