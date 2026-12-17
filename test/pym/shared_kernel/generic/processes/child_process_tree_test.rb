# frozen_string_literal: true

require_relative("../../../../fixtures/lean_ruby")
require_relative("../../../../fixtures/pym_paths")
require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/recorded_groups"
require "pym/shared_kernel/generic/processes/timer"
require "tmpdir"

module PokaYokeMutation
  # What a real process started ends with it, on every system, each in the
  # way this system holds a process with what it starts.
  class ChildProcessTreeTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    # What the process started without a group of its own ends with it: in
    # its group where the system has groups, and in its job on Windows.
    def test_ending_a_process_ends_what_it_started
      started = "puts(spawn(*#{LeanRuby::COMMAND.inspect}, '-e', 'sleep')); $stdout.flush; sleep"
      child, reader = scripted_child(started)
      grandchild = Integer(reader.gets)
      child.end_now

      assert(gone?(grandchild), "What the process started outlived it.")
    ensure
      reader&.close
    end

    # A process that the child starts in a group of its own, as
    # selenium-webdriver starts chromedriver, which the child records as it
    # starts it, ends with the child too: where the system has groups, by
    # the record, and on Windows by the child's job.
    def test_ending_a_process_ends_what_it_started_in_a_group_of_its_own
      Dir.mktmpdir do |folder|
        child, reader = recording_child(folder)
        grandchild = Integer(reader.gets)
        child.end_now
        reader.close

        assert(gone?(grandchild), "What the process started in a group of its own outlived it.")
      end
    end

    # Records the groups that it starts in the folder that it is given, starts
    # a process in a group of its own, says its ID, and runs on.
    RECORDING = <<~RUBY.freeze
      require "pym/project_process/new_groups"
      module PokaYokeMutation
        ProjectProcess::NewGroups.new(SharedKernel::Generic::Processes::RecordedGroups.new(ARGV.first)).install
      end
      own = Process.respond_to?(:setpgid) ? { pgroup: true } : { new_pgroup: true }
      $stdout.binmode
      puts(Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep", **own))
      $stdout.flush
      sleep
    RUBY
    private_constant(:RECORDING)

    private def recording_child(folder)
      reader, writer = IO.pipe
      recorded = SharedKernel::Generic::Processes::RecordedGroups.new(folder)
      child = SharedKernel::Generic::Processes::ChildProcess.started({}, recorded:) do |group|
        start_process(*PymPaths::LEAN_RUBY, "-e", RECORDING, folder, out: writer, **group.spawn_options)
      end
      writer.close
      [child, reader]
    end

    private def gone?(pid)
      deadline = SharedKernel::Generic::Processes::Timer.now + 20
      loop do
        Process.kill(0, pid)
        return false if SharedKernel::Generic::Processes::Timer.now > deadline

        sleep(0.01)
      end
    rescue Errno::ESRCH
      true
    end
  end
end
