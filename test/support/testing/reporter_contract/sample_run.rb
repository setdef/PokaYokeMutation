# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/events"
require "pym/orchestrator/pending"
require "pym/orchestrator/red_rabbit_result"
require "pym/shared_kernel/verification/red_rabbit"
require "pym/shared_kernel/verification/red_rabbit_test"
require_relative "sample_project"

module PokaYokeMutation
  module Testing
    module ReporterContract
      # The results and events of a verification of the source file of
      # `SampleProject`: one red rabbit falsely accepted, one that a poka-yoke
      # rejected, and one with no controls.
      module SampleRun
        Events = Orchestrator::Events
        RedRabbitResult = Orchestrator::RedRabbitResult
        private_constant(:Events, :RedRabbitResult)

        def self.result(from, to, id = 1)
          RedRabbitResult.new(
            red_rabbit: red_rabbit(from, to, id),
            status: "FalselyAccepted",
            status_reason: nil,
            rejected_by: %w[],
            controls: [SampleProject::LABEL_TEST],
            poka_yokes_completed: 1,
            duration_ms: 4.5,
            static: false
          )
        end

        def self.falsely_accepted
          result("> 100", ">= 100")
        end

        def self.rejected(id: 2)
          result("* 2", "/ 2", id).with(
            status: "Rejected",
            status_reason: "Expected 4, got 1",
            rejected_by: [SampleProject::RATE_TEST],
            controls: [SampleProject::RATE_TEST]
          )
        end

        def self.no_controls
          result("100", "101", 3).with(status: "NoControls", controls: [], poka_yokes_completed: nil, duration_ms: nil)
        end

        def self.sources_read
          Events::SourcesRead.new(texts: { SampleProject::SOURCE_FILE => SampleProject::SOURCE })
        end

        def self.events
          results = [falsely_accepted, rejected, no_controls]
          [
            sources_read,
            SampleProject.green_rabbit_test_completed,
            plan_ready(results),
            Events::PulseBeat.new,
            *results.map { |result| Events::RedRabbitTestCompleted.new(result:) },
            Events::RunCompleted.new(results:),
          ]
        end

        def self.without_red_rabbits
          none = Array(nil)
          [
            sources_read,
            SampleProject.green_rabbit_test_completed,
            Events::PlanReady.new(runs: none, unrun: none),
            Events::RunCompleted.new(results: none),
          ]
        end

        def self.ended_at_plan
          results = Orchestrator::Pending.plan(plan_ready([no_controls]))
          [sources_read, SampleProject.green_rabbit_test_completed, Events::RunEndedAtPlan.new(results:)]
        end

        def self.of_every_status
          statuses = RedRabbitResult::STATUSES.each_with_index
          Events::RunCompleted.new(results: statuses.map { |status, id| result("> 100", ">= 100", id).with(status:) })
        end

        def self.red_rabbit(from, to, id)
          start_offset = SampleProject::SOURCE.byteindex(from) or raise(ArgumentError, "#{from} isn't in the sample")
          SharedKernel::Verification::RedRabbit.new(
            id:,
            file: SampleProject::SOURCE_FILE,
            construct_name: "EqualityOperator",
            start_offset:,
            end_offset: start_offset + from.bytesize,
            replacement: to
          )
        end

        def self.plan_ready(results)
          run = SharedKernel::Verification::RedRabbitTest.new(
            red_rabbit: falsely_accepted.red_rabbit,
            static: false,
            poka_yoke_ids: [SampleProject::LABEL_TEST],
            controls: [SampleProject::LABEL_TEST],
            timeout_ms: 1500
          )
          Events::PlanReady.new(runs: [run], unrun: results.select { |result| result.status == "NoControls" })
        end
        private_class_method(:red_rabbit, :plan_ready)
      end
    end
  end
end
