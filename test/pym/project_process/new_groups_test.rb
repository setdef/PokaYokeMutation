# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/new_groups"
require "tmpdir"

module PokaYokeMutation
  # How the project process records each process group that the project's
  # code starts with pgroup: true, with stand-ins for Process and IO, so the
  # tests run in this process on every system.
  class NewGroupsTest < Minitest::Test
    parallelize_me!

    PID = 4242
    private_constant(:PID)

    # Process.spawn and IO.popen as their stand-ins: a spawn gives PID, and an
    # open gives an IO whose pid is PID.
    class Spawner
      def spawn(*, **)
        PID
      end

      def popen(*, **)
        io = Struct.new(:pid).new(PID)
        block_given? ? yield(io) : io
      end
    end
    private_constant(:Spawner)

    def recording(folder)
      SharedKernel::Generic::Processes::RecordedGroups.new(folder)
    end

    def recorded
      Dir.mktmpdir do |folder|
        groups = File.join(folder, "groups")
        spawner = Spawner.new
        ProjectProcess::NewGroups.new(recording(groups)).install([spawner.singleton_class], [spawner.singleton_class])
        yield(spawner)
        recorded_in(File.join(groups, Process.pid.to_s))
      end
    end

    def recorded_in(record)
      File.exist?(record) ? File.read(record).split.map { |pid| Integer(pid, 10) } : []
    end

    def test_a_spawn_with_a_group_of_its_own_is_recorded_however_it_gives_its_options
      groups = recorded do |spawner|
        spawner.spawn("chromedriver", pgroup: true)
        spawner.spawn({}, "chromedriver", { pgroup: true })
        spawner.spawn("chromedriver", { pgroup: 0 })
      end

      assert_equal([PID] * 3, groups)
    end

    def test_a_spawn_in_this_group_or_another_one_is_not
      groups = recorded do |spawner|
        spawner.spawn("ruby")
        spawner.spawn("ruby", pgroup: 7)
        spawner.spawn("ruby", pgroup: false)
      end

      assert_empty(groups)
    end

    def test_an_open_with_a_group_of_its_own_is_recorded_with_a_block_or_without
      opened = nil
      groups = recorded do |spawner|
        spawner.popen(["chromedriver"], pgroup: true)
        opened = spawner.popen(["chromedriver"], "r", { pgroup: true }, &:pid)
      end

      assert_equal([[PID] * 2, PID], [groups, opened])
    end

    # Kernel#spawn is private, and the project's objects stay as they were.
    def test_a_spawn_that_was_private_stays_private_and_is_recorded
      kernel = Module.new { private def spawn(*, **) = PID }
      owner = Class.new { include kernel }
      host = owner.new
      groups = Dir.mktmpdir do |folder|
        ProjectProcess::NewGroups.new(recording(folder)).install([], [], [kernel])
        host.__send__(:spawn, "chromedriver", pgroup: true)
        File.read(File.join(folder, Process.pid.to_s))
      end

      assert_equal([false, "#{PID}\n"], [host.respond_to?(:spawn), groups])
    end

    def test_an_open_that_gives_no_io_records_nothing
      groups = ProjectProcess::NewGroups.new(recording(nil))

      assert_nil(groups.opened(ProjectProcess::SpawnCall.new([], { pgroup: true }), nil))
    end

    # The orchestrator makes the folder of a fresh process.
    def test_a_folder_that_is_there_already_takes_the_records
      Dir.mktmpdir do |folder|
        spawner = Spawner.new
        ProjectProcess::NewGroups.new(recording(folder)).install([spawner.singleton_class], [])
        spawner.spawn("chromedriver", pgroup: true)

        assert_equal("#{PID}\n", File.read(File.join(folder, Process.pid.to_s)))
      end
    end

    def test_a_process_given_no_folder_installs_nothing
      spawner = Spawner.new
      ProjectProcess::NewGroups.new(recording(nil)).install([spawner.singleton_class], [spawner.singleton_class])

      assert_equal(
        [Spawner],
        spawner.singleton_class.ancestors.take_while { |ancestor| ancestor != Object }
        .drop(1)
      )
    end
  end
end
