# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/process_group"

module PokaYokeMutation
  # How the orchestrator starts a process in a group whose keeper starts
  # first, with a stand-in for Process and the way of a system with groups,
  # on every system.
  class ChildProcessStartTest < Minitest::Test
    ChildProcess = SharedKernel::Generic::Processes::ChildProcess
    Single = SharedKernel::Generic::Processes::ProcessGroup::Single
    private_constant(:ChildProcess, :Single)

    parallelize_me!

    include IsolationStandIns

    GROUPED = SharedKernel::Generic::Processes::ProcessGroup::Grouped
    private_constant(:GROUPED)

    # The keeper starts before the process, so the process is never without
    # one, and the process joins the keeper's group.
    def test_a_process_starts_in_the_group_of_a_keeper_that_started_first
      process = FakeProcess.new
      child = ChildProcess.started({}, process, GROUPED) do |group|
        process.spawn("ruby", group.spawn_options)
      end

      assert_equal([%i[spawn keeper], [:spawn, "ruby", { pgroup: FakeProcess::KEEPER }]], process.calls)
      assert_equal(FakeProcess::PID, child.pid)
    end

    def test_a_start_that_fails_kills_the_group_and_reaps_its_keeper
      process = FakeProcess.new

      assert_raises(Errno::ENOENT) do
        ChildProcess.started({}, process, GROUPED) { raise(Errno::ENOENT, "ruby") }
      end
      assert_equal(
        [%i[spawn keeper], [:kill, :KILL, -FakeProcess::KEEPER], [:wait2, FakeProcess::KEEPER]],
        process.calls
      )
    end

    # Where the system has no groups, the process starts in a group of its own
    # that a Ctrl-C at the console doesn't reach, and nothing else starts.
    def test_a_process_on_a_system_without_groups_starts_alone_in_a_group_of_its_own
      process = FakeProcess.new
      ChildProcess.started({}, process, Single) do |group|
        process.spawn("ruby", group.spawn_options)
      end

      assert_equal([[:spawn, "ruby", { new_pgroup: true }]], process.calls)
    end
  end
end
