# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "tmpdir"

module PokaYokeMutation
  # How long stopping the parent that forks waits for it to end: its grace,
  # which the end of its results pipe cuts short, and never more, however much
  # the parent writes meanwhile.
  class ParentProcessGraceTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    # Stands in for the results pipe of a parent that never ends, and records
    # how long the orchestrator waited for it to end.
    class OpenResults
      attr_reader :waited

      def wait_readable(seconds)
        @waited = seconds
        nil
      end

      def close
        nil
      end
    end
    private_constant(:OpenResults)

    def grace_given(*grace)
      results = OpenResults.new
      stop(results, *grace)
      results.waited.round
    end

    def stop(results, *grace)
      input, commands = IO.pipe
      input.close
      pipes = Orchestrator::Isolation::ParentPipes.new(commands:, results:)
      child = fake_child
      Orchestrator::Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir("pym-fork-"), *grace).stop
    end

    # Stands in for the results pipe of a parent that writes without pause and
    # never ends.
    class BusyResults
      def wait_readable(_seconds)
        self
      end

      def read_nonblock(_bytes, exception: true)
        "x" * 64 if exception == false
      end

      def close
        nil
      end
    end
    private_constant(:BusyResults)

    def test_stopping_the_parent_gives_its_process_the_grace_the_parent_was_given
      assert_equal(3, grace_given(3))
    end

    def test_stopping_the_parent_gives_its_process_the_default_grace_when_the_parent_was_given_none
      assert_equal(Orchestrator::Isolation::ParentProcess::GRACE_SECONDS, grace_given)
    end

    def test_a_parent_that_writes_without_pause_has_its_grace_and_no_more
      began = SharedKernel::Generic::Processes::Timer.now
      stop(BusyResults.new, 0.05)

      assert_operator(SharedKernel::Generic::Processes::Timer.now - began, :<, 5)
    end
  end
end
