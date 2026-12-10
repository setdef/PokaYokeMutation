# frozen_string_literal: true

require_relative("../../../../../fixtures/lean_ruby")
require_relative("../../../../../support/locked_gems")
require_relative("../../../../../test_helper")
require "minitest/mock"
require "open3"
require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_child"
require "pym/orchestrator/language_constructs/instrumenter/parsing/worker_stderr"

module PokaYokeMutation
  # This class runs serially because its tests replace `Process.kill`, which every thread shares.
  class ParsingWorkerChildTest < Minitest::Test
    def teardown
      @child&.stop
    end

    def child
      @child ||= begin
        input, output, waiter = Open3.popen2(LockedGems.environment, *LeanRuby::COMMAND, "-e", "sleep")
        errors = Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerStderr.open
        Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerChild.new(input, output, waiter, errors)
      end
    end

    def test_halting_ends_the_process_and_leaves_the_file_of_standard_error
      child.halt

      assert_equal([false, ""], [child.running?, child.last_lines])
    end

    def test_the_signal_may_find_the_process_gone
      Process.stub(:kill, -> (*) { raise(Errno::ESRCH) }) { child.__send__(:kill) }

      assert_predicate(child, :running?)
    end
  end
end
