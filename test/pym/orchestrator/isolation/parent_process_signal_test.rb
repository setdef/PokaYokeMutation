# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "fileutils"
require "pym/orchestrator/isolation"
require "tmpdir"

module PokaYokeMutation
  # What the orchestrator leaves behind when a signal interrupts it as it stops
  # the parent that forks: a second signal cuts the parent's grace short, and
  # the parent is ended and the folder deleted all the same, without waiting.
  class ParentProcessSignalTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    parallelize_me!

    include IsolationStandIns

    # Stands in for the results pipe of a parent that a signal interrupts the
    # orchestrator's wait for, and notes whether the folder stood then.
    class InterruptedResults
      attr_reader :folder_stood

      def initialize(folder)
        @folder = folder
      end

      def wait_readable(_seconds)
        @folder_stood = Dir.exist?(@folder)
        raise(Interrupt)
      end
    end
    private_constant(:InterruptedResults)

    def parent(process, results, folder)
      input, commands = IO.pipe
      input.close
      child = fake_child(process)
      Isolation::ParentProcess.new(child, Isolation::ParentPipes.new(commands:, results:), folder)
    end

    def test_a_signal_while_the_parent_is_given_its_grace_ends_the_parent_and_deletes_its_folder
      folder = Dir.mktmpdir("pym-fork-")
      results = InterruptedResults.new(folder)
      process = FakeProcess.new

      assert_raises(Interrupt) { parent(process, results, folder).stop }
      assert_equal(
        [true, false, [*keeping, [:wait2, FakeProcess::PID, Process::WNOHANG], *rest_killed]],
        [results.folder_stood, Dir.exist?(folder), process.calls]
      )
    ensure
      FileUtils.remove_entry(folder, true) if folder
    end
  end
end
