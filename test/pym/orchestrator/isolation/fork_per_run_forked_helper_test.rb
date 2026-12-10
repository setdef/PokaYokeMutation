# frozen_string_literal: true

require_relative("../../../fixtures/scripted_parent/scripted_parent")
require_relative("../../../support/unbundled_isolations")
require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/parent_process"
require "pym/orchestrator/test_runner_advice"
require_relative("../../../support/testing")

module PokaYokeMutation
  # What the adapter that forks does when the project's test helper forks a
  # process that lives on, with no exec, as a helper that forks a server does.
  # The orchestrator learns that the parent ended from the end of the parent's
  # pipe for results, and a forked process inherits that pipe, so a process
  # that kept it would make the orchestrator wait for that process: a stop
  # would wait out the parent's whole grace of 10 seconds, and a parent that
  # ended would be reported only once the forked process ended. A real parent
  # loads the isolation contract's sample project. Where the system has no fork,
  # a scripted parent starts the process that lives on and ends at the same
  # moments, with nothing of the project loaded.
  class ForkPerRunForkedHelperTest < Minitest::Test
    parallelize_me!

    # Forks a process that outlives the parent's load, in the parent's group,
    # and notes its process ID so the test can end it however the run goes.
    HELPER = <<~RUBY
      forked = Process.fork { sleep(50) }
      File.write(File.expand_path("../forked", __dir__), forked.to_s)
    RUBY
    # Ends the parent before it says it is ready.
    KILLED_WHILE_LOADING = "Process.kill(:KILL, Process.pid)\n"
    # Ends the parent from the green rabbit test's child, before the child's first poka-yoke.
    KILLED_IN_GREEN_RABBIT_TEST = <<~RUBY
      Minitest::Test.prepend(Module.new { def setup = Process.kill(:KILL, Process.ppid) })
    RUBY
    # Far more than a step takes, with the parent's load, and less than the
    # forked process lives, which a step held up by the process would wait out.
    SECONDS = 40
    # Far more than a stop takes, and less than the parent's grace, which a stop
    # held up by the process would wait out.
    STOP_SECONDS = Orchestrator::Isolation::ParentProcess::GRACE_SECONDS - 1
    private_constant(:HELPER, :KILLED_WHILE_LOADING, :KILLED_IN_GREEN_RABBIT_TEST, :SECONDS, :STOP_SECONDS)

    def test_a_process_that_the_test_helper_forked_leaves_the_stop_as_quick_as_without_it
      with_helper(HELPER) do |sample|
        adapter = started(sample, nil)

        assert_operator(seconds { adapter.stop }, :<, STOP_SECONDS)
      end
    end

    def test_a_parent_that_ended_while_it_loaded_is_reported_before_the_forked_process_ends
      with_helper(HELPER + KILLED_WHILE_LOADING) do |sample|
        error = nil
        took = seconds { error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { started(sample, :loading) } }

        assert_operator(took, :<, SECONDS, error.message)
      end
    end

    def test_a_parent_that_ended_during_the_green_rabbit_test_ends_the_green_rabbit_test_before_the_forked_process_ends
      with_helper(HELPER + KILLED_IN_GREEN_RABBIT_TEST) do |sample|
        adapter = started(sample, :run)
        took = seconds { assert_raises(SharedKernel::Protocol::RunMessages::Error) { adapter.green_rabbit_test(config) } }

        assert_operator(took, :<, SECONDS)
      ensure
        adapter&.stop
      end
    end

    private def with_helper(source)
      Testing::IsolationContract::SampleProject.open(static: false) do |sample|
        helper = File.join(sample.root, "test", "test_helper.rb")
        File.write(helper, File.read(helper) + source)
        yield(sample)
      ensure
        end_forked(sample.root)
      end
    end

    private def config
      Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest")
    end

    private def started(sample, ends)
      launch = parent_launch(sample, ends)
      adapter = Orchestrator::Isolation::ForkPerRun.new(sample.cache, sample.root, launch, advice: Orchestrator::TestRunnerAdvice)
      adapter.start(config)
      adapter
    end

    private def parent_launch(sample, ends)
      process = UnbundledIsolations::UnbundledProcess.new
      ScriptedParent.for_system(sample.cache, sample.root, process, server: File.join(sample.root, "forked"), ends:)
    end

    private def seconds
      began = SharedKernel::Generic::Processes::Timer.now
      yield
      SharedKernel::Generic::Processes::Timer.now - began
    end

    private def end_forked(root)
      path = File.join(root, "forked")
      Process.kill(:KILL, Integer(File.read(path))) if File.exist?(path)
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end
  end
end
