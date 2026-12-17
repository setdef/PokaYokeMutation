# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/timer"

module PokaYokeMutation
  # How a process and what it started are ended with process groups, and on
  # the system without them. Each way is checked on every system with a stand-in for
  # Process, and the system's own way with a real process.
  class ProcessGroupTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    ProcessGroup = SharedKernel::Generic::Processes::ProcessGroup
    private_constant(:ProcessGroup)

    def test_a_system_with_groups_starts_each_process_in_a_group_and_kills_the_group
      process = FakeProcess.new
      ProcessGroup.kill(42, process, ProcessGroup::Grouped)

      assert_equal([{ pgroup: true }, { pgroup: 7 }], [ProcessGroup::Grouped.spawn_options(true), ProcessGroup::Grouped.spawn_options(7)])
      assert_equal([[:kill, :KILL, -42]], process.calls)
    end

    def test_a_system_where_a_fork_can_escape_a_kill_of_its_group_kills_the_group_until_nothing_in_it_runs
      process = Reaching.new(2, Errno::EPERM)
      ProcessGroup.kill(42, process, ProcessGroup::Swept)

      assert_equal([{ pgroup: 7 }, -42], [ProcessGroup::Swept.spawn_options(7), ProcessGroup::Swept.target(42)])
      assert_equal([[:kill, :KILL, -42]] * 3, process.calls)
    end

    # macOS lets a child that a member of a group forks during a kill of the
    # group escape the kill, and Linux doesn't.
    def test_the_system_has_groups_where_process_groups_exist_and_kills_them_until_nothing_runs_on_macos
      groups = RUBY_PLATFORM.include?("darwin") ? ProcessGroup::Swept : ProcessGroup::Grouped
      expected = Process.respond_to?(:setpgid) ? groups : ProcessGroup::JobHeld
      system = ProcessGroup::SYSTEM.is_a?(ProcessGroup::JobHeld) ? ProcessGroup::JobHeld : ProcessGroup::SYSTEM

      assert_equal(expected, system)
    end

    def test_a_system_with_groups_keeps_a_group_with_a_keeper_that_watches_this_process
      process = FakeProcess.new

      assert_equal(FakeProcess::KEEPER, ProcessGroup::Grouped.keep({}, process))
      assert_equal([%i[spawn keeper]], process.calls)
    end

    def test_a_process_on_a_system_with_groups_joined_its_group_as_it_started
      process = FakeProcess.new
      adopted = [ProcessGroup::Grouped, ProcessGroup::Swept].map { |system| system.adopt(FakeProcess::KEEPER, FakeProcess::PID) }

      assert_equal([[nil, nil], []], [adopted, process.calls])
    end

    def test_a_system_with_groups_releases_a_group_by_reaping_its_keeper
      process = FakeProcess.new
      released = [ProcessGroup::Grouped, ProcessGroup::Swept].map { |system| system.release(FakeProcess::KEEPER, process) }

      assert_equal([[nil, nil], [[:wait2, FakeProcess::KEEPER]] * 2], [released, process.calls])
    end

    def test_a_keeper_that_something_else_reaped_is_released_all_the_same
      assert_nil(ProcessGroup::Grouped.release(FakeProcess::PID, Answering.new(Errno::ECHILD)))
    end

    # A group that the test's process started and recorded: Swept kills it
    # until nothing in it runs, as it kills the test's own group.
    def test_a_recorded_group_is_killed_as_the_system_kills_a_group
      grouped = FakeProcess.new
      swept = Reaching.new(1, Errno::ESRCH)
      ProcessGroup.kill_group(51, grouped, ProcessGroup::Grouped)
      ProcessGroup.kill_group(51, swept, ProcessGroup::Swept)

      assert_equal([[[:kill, :KILL, -51]], [[:kill, :KILL, -51]] * 2], [grouped.calls, swept.calls])
    end

    def test_nothing_left_to_end_is_no_error
      [Errno::ESRCH, Errno::EPERM].each do |error|
        assert_nil(ProcessGroup.kill(42, FakeProcess.new(kill_error: error), ProcessGroup::Grouped))
        assert_nil(ProcessGroup.kill_group(42, FakeProcess.new(kill_error: error), ProcessGroup::Grouped))
      end
    end

    def test_a_kill_ends_a_real_process
      group = SharedKernel::Generic::Processes::KeptGroup.new({})
      pid = start_process(*LeanRuby::COMMAND, "-e", "sleep", **group.spawn_options)
      group.adopt(pid)
      ProcessGroup.kill(Integer(group.id))

      # On Windows, the process that KILL ends exits with status 0.
      assert(Process.detach(pid).join(20), "The process outlived its KILL.")
    ensure
      group&.release
    end
  end
end
