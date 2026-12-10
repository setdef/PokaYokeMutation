# frozen_string_literal: true

require_relative("../../../fixtures/lean_ruby")
require_relative("../../../fixtures/scripted_parent/scripted_parent")
require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/parent_process"
require "pym/orchestrator/test_runner_advice"
require_relative("../../../support/testing")

module PokaYokeMutation
  # How long stopping the adapter that forks takes when the project's test
  # helper starts a process that lives on, as one that starts a server does.
  # The orchestrator learns that the parent ended from the end of the parent's
  # pipe for results, so a process that holds that pipe would make the stop
  # wait out the parent's whole grace of 10 seconds. Where the system has fork, a
  # real parent loads the isolation contract's sample project. Where it has
  # none, a scripted parent starts the process that lives on, in the same way.
  class ForkPerRunStopTest < Minitest::Test
    parallelize_me!

    # Starts a process that outlives the parent's load, in the parent's group,
    # and notes its process ID so the test can end it however the stop goes.
    HELPER = <<~RUBY.freeze
      pid = Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "sleep(60)", out: File::NULL, err: File::NULL)
      File.write(File.expand_path("../server", __dir__), pid.to_s)
    RUBY
    # Far more than a stop takes, and less than the parent's grace, which a
    # stop held up by the process would wait out.
    STOP_SECONDS = Orchestrator::Isolation::ParentProcess::GRACE_SECONDS - 1
    private_constant(:HELPER, :STOP_SECONDS)

    def test_a_process_that_the_test_helper_started_leaves_the_stop_as_quick_as_without_it
      Testing::IsolationContract::SampleProject.open(static: false) do |sample|
        assert_operator(seconds_to_stop(started(sample)), :<, STOP_SECONDS)
      ensure
        end_server(sample.root)
      end
    end

    private def started(sample)
      helper = File.join(sample.root, "test", "test_helper.rb")
      File.write(helper, File.read(helper) + HELPER)
      adapter = Orchestrator::Isolation::ForkPerRun.new(sample.cache, sample.root, parent_launch(sample), advice: Orchestrator::TestRunnerAdvice)
      adapter.start(Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest"))
      adapter
    end

    private def parent_launch(sample)
      ScriptedParent.for_system(sample.cache, sample.root, server: File.join(sample.root, "server"))
    end

    private def seconds_to_stop(adapter)
      began = SharedKernel::Generic::Processes::Timer.now
      adapter.stop
      SharedKernel::Generic::Processes::Timer.now - began
    end

    private def end_server(root)
      path = File.join(root, "server")
      Process.kill(:KILL, Integer(File.read(path))) if File.exist?(path)
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end
  end
end
