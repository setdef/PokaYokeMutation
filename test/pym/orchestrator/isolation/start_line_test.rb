# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  # The line on its standard input that lets a fresh process start, which
  # the process waits for before it loads the project's code, and which the
  # orchestrator writes once the spawn has put the process in its group, with
  # a stand-in for Process, on every system.
  class StartLineTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    RECIPE = SharedKernel::Protocol::TestRunnerRecipe.new("minitest")
    private_constant(:RECIPE)

    # A FakeProcess that keeps a copy of the standard input of each process
    # it starts, which a test reads.
    class Reading < FakeProcess
      attr_reader :input

      def spawn(*arguments)
        options = arguments.last
        @input = options[:in].dup if options.is_a?(Hash) && options[:in].is_a?(IO)
        super
      end
    end
    private_constant(:Reading)

    def launched(launch, run)
      fresh = Orchestrator::Isolation::FreshRun.judged(run, Orchestrator::Isolation::FreshFolder.made, 1) { nil }
      fresh.launch(launch, RECIPE)
      fresh
    end

    def test_a_fresh_process_gets_the_line_and_then_the_end_of_its_input
      process = Reading.new
      fresh = launched(
        Orchestrator::Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(process)),
        sample_run(7, static: true)
      )

      assert_equal("\n", process.input.read)
    ensure
      process.input&.close
      fresh&.stop
    end

    # The release comes later, on the same pipe.
    def test_a_process_ahead_of_its_run_gets_the_line_at_once
      process = Reading.new
      fresh = launched(
        Orchestrator::Isolation::AheadLaunch.new("/cache", "/project", stand_in_host(process)),
        sample_run(7)
      )

      assert_equal("\n", process.input.gets)
    ensure
      process.input&.close
      fresh&.stop
    end
  end
end
