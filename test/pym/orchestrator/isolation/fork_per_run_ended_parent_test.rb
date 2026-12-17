# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "json"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation"
require "pym/orchestrator/test_runner_advice"
require "tmpdir"

module PokaYokeMutation
  # What the fork adapter does when the parent has ended before it is given a
  # run, with a stand-in for its process, so the test runs on every system.
  class ForkPerRunEndedParentTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    # Says it is ready, and has ended by the time anything gives it a run: the
    # pipe that carries its runs has no reader.
    class EndedLaunch
      def initialize(process, system)
        @process = process
        @system = system
      end

      def call(_runner)
        _, commands = IO.pipe.tap { |input, _| input.close }
        results, output = IO.pipe
        output.puts(JSON.generate({ ready: true }))
        output.close
        child = SharedKernel::Generic::Processes::ChildProcess.started({}, @process, @system) { IsolationStandIns::FakeProcess::PID }
        pipes = Orchestrator::Isolation::ParentPipes.new(commands:, results:)
        Orchestrator::Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir)
      end
    end
    private_constant(:EndedLaunch)

    def test_the_adapter_raises_its_error_when_the_parent_has_ended_before_it_is_given_a_run
      process = FakeProcess.new
      launch = EndedLaunch.new(process, stand_in_system(process))
      isolation = Orchestrator::Isolation::ForkPerRun.new("/cache", "/project", launch, advice: Orchestrator::TestRunnerAdvice)
      isolation.start(Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest"))
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { isolation.run_all([sample_run(1)]) { nil } }

      assert_includes(error.message, "The fork parent ended before it read what pym gave it to fork.")
    ensure
      isolation&.stop
    end
  end
end
