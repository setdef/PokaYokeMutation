# frozen_string_literal: true

require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/recorded_groups"
require "tmpdir"

module PokaYokeMutation
  # The process groups that a process recorded as it started them, which die
  # with its own group, with a stand-in for Process, on every system.
  class RecordedGroupsTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    GROUPED = SharedKernel::Generic::Processes::ProcessGroup::Grouped
    private_constant(:GROUPED)

    def recorded_in(lines)
      Dir.mktmpdir do |folder|
        File.write(File.join(folder, FakeProcess::PID.to_s), lines)
        yield(SharedKernel::Generic::Processes::RecordedGroups.new(folder), folder)
      end
    end

    def test_each_group_that_the_process_recorded_is_killed_once
      process = FakeProcess.new
      recorded_in("51\n52\n") do |groups, _|
        2.times { groups.of(FakeProcess::PID).kill(process, GROUPED) }
      end

      assert_equal([[:kill, :KILL, -51], [:kill, :KILL, -52]], process.calls)
    end

    def test_the_record_is_gone_once_its_groups_are_killed
      gone = recorded_in("51\n") do |groups, folder|
        groups.of(FakeProcess::PID).kill(FakeProcess.new, GROUPED)
        Dir.children(folder)
      end

      assert_empty(gone)
    end

    def test_a_group_with_nothing_left_in_it_is_no_error
      recorded_in("51\n") do |groups, _|
        assert_nil(groups.of(FakeProcess::PID).kill(FakeProcess.new(kill_error: Errno::ESRCH), GROUPED))
      end
    end

    def test_a_group_that_this_process_records_is_one_that_its_reaper_kills
      process = FakeProcess.new
      Dir.mktmpdir do |folder|
        groups = SharedKernel::Generic::Processes::RecordedGroups.new(File.join(folder, "groups"))
        2.times { groups.open }
        groups.record(51)
        groups.of(Process.pid).kill(process, GROUPED)
      end

      assert_equal([[:kill, :KILL, -51]], process.calls)
    end

    # A process that the recording process forks, as Rails' isolated tests and
    # parallel workers are, keeps the name that it inherited, so the reaper
    # of the recording process finds the groups that it starts.
    def test_a_group_is_recorded_under_the_id_that_the_folder_was_opened_by
      Dir.mktmpdir do |folder|
        groups = SharedKernel::Generic::Processes::RecordedGroups.new(folder)
        groups.open(FakeProcess::PID)
        groups.record(51)

        assert_equal(["51\n"], [File.read(File.join(folder, FakeProcess::PID.to_s))])
      end
    end

    def test_a_group_started_before_the_folder_is_opened_is_not_recorded
      Dir.mktmpdir do |folder|
        SharedKernel::Generic::Processes::RecordedGroups.new(folder).record(51)

        assert_empty(Dir.children(folder))
      end
    end

    def test_nowhere_to_record_records_nothing
      nowhere = SharedKernel::Generic::Processes::RecordedGroups.new(nil)

      assert_equal([false, nil, nil], [nowhere.recording?, nowhere.open, nowhere.record(51)])
    end

    def test_a_process_that_recorded_nothing_another_process_or_no_folder_kills_nothing
      process = FakeProcess.new
      recorded_in("51\n") do |groups, _|
        [groups, groups.of(FakeProcess::KEEPER)].each { |unrecorded| unrecorded.kill(process, GROUPED) }
      end
      SharedKernel::Generic::Processes::RecordedGroups.new(nil).of(FakeProcess::PID).kill(process, GROUPED)

      assert_empty(process.calls)
    end
  end
end
