# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/fresh_folder"
require "pym/orchestrator/isolation/fresh_run"
require "pym/shared_kernel/protocol/run_messages/error"

module PokaYokeMutation
  # The events that each stage of a fresh run refuses: every event a stage
  # doesn't take raises a fault of Poka-Yoke Mutation, and a stage with nothing
  # left takes only a stop.
  class FreshRunStageTest < Minitest::Test
    parallelize_me!

    include IsolationStandIns

    def test_a_run_whose_process_never_started_can_take_no_event_of_a_running_one
      folder = Orchestrator::Isolation::FreshFolder.made
      run = Orchestrator::Isolation::FreshRun.new(sample_run(7, static: true), folder, 0) { nil }
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { run.wake_in }

      assert_equal(
        "A fresh run in the stage PokaYokeMutation::Orchestrator::Isolation::FreshRun::Made got wake_in, " \
          "which that stage doesn't take.",
        error.message
      )
    ensure
      folder&.remove
    end

    # Every event that a stage may take but stop, with its arguments.
    EVENTS = [
      [:spawn, nil, nil, nil],
      [:outputs],
      [:take, []],
      [:wake_in],
      [:done?],
      [:release, nil],
      [:reap],
      [:land, nil],
    ].freeze
    private_constant(:EVENTS)

    def test_a_stage_with_nothing_left_takes_only_a_stop
      stage = Orchestrator::Isolation::FreshRun::Stage.new
      refused = EVENTS.filter_map do |event, *arguments|
        stage.public_send(event, *arguments)
      rescue SharedKernel::Protocol::RunMessages::Error => e
        e.message.include?("got #{event},") && event
      end

      assert_equal([EVENTS.map(&:first), nil, false], [refused, stage.stop, stage.ahead?])
    end
  end
end
