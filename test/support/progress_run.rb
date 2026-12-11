# frozen_string_literal: true

require_relative("../test_helper")
require_relative("manual_clock")
require "pym/orchestrator/events"
require "pym/orchestrator/red_rabbit_result"
require "pym/orchestrator/reporters/progress"
require "pym/shared_kernel/verification/green_rabbit_test_result"
require "pym/shared_kernel/verification/poka_yoke"
require "pym/shared_kernel/verification/poka_yoke_result"
require "pym/shared_kernel/verification/red_rabbit"
require "pym/shared_kernel/verification/red_rabbit_test"
require "stringio"

module PokaYokeMutation
  # The events of a verification of four red rabbits, for the tests of the
  # progress reporter. The green rabbit test has a slow poka-yoke that takes
  # 30 ms and a fast one that takes 10 ms, and takes 5 ms besides, so the
  # plan's three red rabbit tests weigh 30, 15 (a static red rabbit's test of
  # the fast poka-yoke, which adds the 5 ms), and 10: 55 in all. The fourth red
  # rabbit has no controls, so `pym` leaves it out of the work.
  module ::ProgressRun
    Events = Orchestrator::Events
    RedRabbitResult = Orchestrator::RedRabbitResult
    Reporters = Orchestrator::Reporters
    private_constant(:Events, :RedRabbitResult, :Reporters)

    PokaYokeResult = SharedKernel::Verification::PokaYokeResult
    RedRabbitTest = SharedKernel::Verification::RedRabbitTest
    private_constant(:PokaYokeResult, :RedRabbitTest)

    def self.poka_yoke(id)
      SharedKernel::Verification::PokaYoke.new(id:, name: id, file: nil, location: nil)
    end

    def self.red_rabbit(id)
      SharedKernel::Verification::RedRabbit.new(
        id:, file: "lib/a.rb", construct_name: "EqualityOperator", start_offset: 0, end_offset: 1, replacement: "-"
      )
    end

    def self.green_rabbit_test(durations = [["slow", 30.0], ["fast", 10.0]], total: 45.0)
      results = durations.map do |id, duration_ms|
        PokaYokeResult.new(poka_yoke: poka_yoke(id), status: "passed", failure_message: nil, duration_ms:)
      end
      result = SharedKernel::Verification::GreenRabbitTestResult.new(
        results:, buckets: {}, static_bucket: [], files_loaded_in_poka_yokes: [], duration_ms: total
      )
      Events::GreenRabbitTestCompleted.new(result:)
    end

    def self.run(id, poka_yoke_id, static: false)
      ids = [poka_yoke_id]
      RedRabbitTest.new(red_rabbit: red_rabbit(id), static:, poka_yoke_ids: ids, controls: ids, timeout_ms: 1500)
    end

    def self.plan(runs = [run(1, "slow"), run(2, "fast", static: true), run(3, "fast")])
      Events::PlanReady.new(runs:, unrun: [])
    end

    def self.red_rabbit_test_completed(id, status)
      Events::RedRabbitTestCompleted.new(result: RedRabbitResult.unrun(red_rabbit(id), status))
    end

    def self.pulse_beat
      Events::PulseBeat.new
    end

    def self.completed
      Events::RunCompleted.new(results: [])
    end

    def self.aborted
      Events::RunAborted.new(error: RuntimeError.new("boom"))
    end

    # What a test of the reporter does: builds it on a stand-in stream with the
    # clock above, and plays events to it.
    module Hearing
      def build(terminal:, color: false)
        @clock = ManualClock.new
        @io = StringIO.new
        ink = Reporters::Ink.new(enabled: color)
        display = if terminal
          Reporters::Progress::Animated.new(@io, 200, ink)
        else
          Reporters::Progress::Logged.new(@io, ink)
        end
        @reporter = Reporters::Progress.new(display:, clock: @clock)
      end

      def hear(*events)
        events.each { |event| @reporter.call(event) }
      end

      def start
        hear(ProgressRun.green_rabbit_test, ProgressRun.plan)
      end
    end
  end
end
