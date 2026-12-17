# frozen_string_literal: true

require_relative("../../../../fixtures/lean_ruby")
require_relative("../../../../support/isolation_stand_ins")
require "pym/shared_kernel/generic/processes/child_process"
require "pym/shared_kernel/generic/processes/timer"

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
