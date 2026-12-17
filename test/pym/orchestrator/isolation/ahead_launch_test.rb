# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  # How the orchestrator starts a process ahead of its run, with a stand-in for
  # Process, on every system.
  class AheadLaunchTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    # A process that starts ahead of its red rabbit test holds its slot from its
    # start, as every fresh process does, and has no red rabbit active while it
    # loads.
    def test_a_process_ahead_of_its_run_starts_with_its_slot_and_no_red_rabbit_active
      process = FakeProcess.new
      fresh = Orchestrator::Isolation::FreshRun.judged(sample_run(7), Orchestrator::Isolation::FreshFolder.made, 1) { nil }
      fresh.launch(Orchestrator::Isolation::AheadLaunch.new("/cache", "/project", stand_in_host(process)), SharedKernel::Protocol::TestRunnerRecipe.new("minitest"))
      variables = { SharedKernel::Protocol::ActiveRedRabbitVariable::NAME => nil, SharedKernel::Protocol::WorkerVariable::NAME => "1" }
      expected = SharedKernel::Protocol::ChildEnvironment.with(variables)

      assert_equal(expected, own_spawn(process)[1])
    ensure
      fresh&.stop
    end

    def test_a_static_red_rabbit_is_refused_with_the_reason_it_needs_a_process_of_its_own
      fresh = Orchestrator::Isolation::FreshRun.judged(sample_run(3, static: true), Orchestrator::Isolation::FreshFolder.made, 1) { nil }
      launch = Orchestrator::Isolation::AheadLaunch.new("/cache", "/project", stand_in_host(FakeProcess.new))
      error = assert_raises(ArgumentError) { fresh.launch(launch, SharedKernel::Protocol::TestRunnerRecipe.new("minitest")) }

      assert_equal(
        "Red rabbit 3 is static, so pym runs it through the poka-yokes in a fresh process that starts with the " \
          "red rabbit active. A process that starts ahead loads your code with no red rabbit active.",
        error.message
      )
    ensure
      fresh&.stop
    end
  end
end
