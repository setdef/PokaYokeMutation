# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")

module PokaYokeMutation
  # How a process's group keeps its ID, on a system with groups and on one
  # without. Each system is passed in with a stand-in for Process, so that both
  # run on every system.
  class KeptGroupTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    GROUPED = SharedKernel::Generic::Processes::ProcessGroup::Grouped
    SINGLE = SharedKernel::Generic::Processes::ProcessGroup::Single
    # The environment that the tests give each keeper.
    ENVIRONMENT = { PYM_KEPT_GROUP_TEST: nil }.transform_keys(&:to_s).freeze
    private_constant(:GROUPED, :SINGLE, :ENVIRONMENT)

    def kept(process, system)
      SharedKernel::Generic::Processes::KeptGroup.new(ENVIRONMENT, process, system)
    end

    # The keeper leads the group, so a process joins the group by the
    # keeper's ID, and a kill of the group reaches the process by it too.
    def test_a_group_on_a_system_with_groups_is_its_keepers_and_a_process_joins_it
      group = kept(FakeProcess.new, GROUPED)

      assert_equal([FakeProcess::KEEPER, { pgroup: FakeProcess::KEEPER }], [group.id, group.spawn_options])
    end

    def test_a_group_on_a_system_with_groups_is_killed_once_and_its_keeper_reaped
      process = FakeProcess.new
      group = kept(process, GROUPED)
      2.times { group.kill_rest }

      assert_equal(
        [%i[spawn keeper], [:kill, :KILL, -FakeProcess::KEEPER], [:wait2, FakeProcess::KEEPER]],
        process.calls
      )
    end

    def test_a_keeper_starts_with_the_environment_that_the_group_is_given
      process = FakeProcess.new
      kept(process, GROUPED).kill(FakeProcess::PID)

      assert_equal(ENVIRONMENT, process.keeper_spawns.first.first)
    end

    def test_a_kill_of_the_group_reaches_it_by_its_keeper_and_leaves_the_keeper_until_the_group_is_released
      process = FakeProcess.new
      group = kept(process, GROUPED)
      group.kill(FakeProcess::PID)
      before = process.calls.dup
      2.times { group.release }

      assert_equal([%i[spawn keeper], [:kill, :KILL, -FakeProcess::KEEPER]], before)
      assert_equal([*before, [:wait2, FakeProcess::KEEPER]], process.calls)
    end

    def test_a_group_on_a_system_without_groups_has_no_keeper_and_kills_the_process_alone
      process = FakeProcess.new
      group = kept(process, SINGLE)
      group.kill_rest
      group.release
      left_alone = process.calls.dup
      group.kill(FakeProcess::PID)

      assert_equal([nil, { new_pgroup: true }], [group.id, group.spawn_options])
      assert_equal([[], [[:kill, :KILL, FakeProcess::PID]]], [left_alone, process.calls])
    end
  end
end
