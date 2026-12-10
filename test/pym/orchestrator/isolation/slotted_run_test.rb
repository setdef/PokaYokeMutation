# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/slotted_run"

module PokaYokeMutation
  # The environment that a fresh red rabbit test's process starts with: its
  # slot, and its red rabbit active, or none for a process that starts ahead of
  # its red rabbit test.
  class SlottedRunTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    def test_the_environment_holds_the_slot_and_the_runs_red_rabbit
      environment = Orchestrator::Isolation::SlottedRun.new(run: sample_run(7), slot: 2).environment

      assert_equal(%w[7 2], environment.values_at(SharedKernel::Protocol::ActiveRedRabbitVariable::NAME, SharedKernel::Protocol::WorkerVariable::NAME))
    end

    def test_the_environment_of_a_process_ahead_of_its_run_holds_the_slot_and_no_red_rabbit
      environment = Orchestrator::Isolation::SlottedRun.new(run: sample_run(7), slot: 2).environment(nil)

      assert_equal([nil, "2"], environment.values_at(SharedKernel::Protocol::ActiveRedRabbitVariable::NAME, SharedKernel::Protocol::WorkerVariable::NAME))
    end
  end
end
