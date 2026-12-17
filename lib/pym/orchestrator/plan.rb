# frozen_string_literal: true

require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "events/plan_ready"
require_relative "plan/before_hook"
require_relative "plan/error"
require_relative "plan/fates"
require_relative "plan/map"
require_relative "plan/static_ignoring_map"
require_relative "plan/time_limit"
require_relative "red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Plan
      LOADED_BEFORE_HOOK = "Ruby loaded this file before pym could build its red rabbits into it, as when Bundler " \
        "loads it while it sets up the project's bundle, so pym can't run this red rabbit through your poka-yokes."
      STATIC = "This red rabbit is in code that runs once, when Ruby loads its file, and ignore-static is on, so pym " \
        "doesn't run it through your poka-yokes."
      UNRUN_STATUSES = { before_hook: "Ignored", static: "Ignored", no_controls: "NoControls" }.freeze
      UNRUN_REASONS = { before_hook: LOADED_BEFORE_HOOK, static: STATIC }.freeze
      private_constant(:LOADED_BEFORE_HOOK, :STATIC, :UNRUN_STATUSES, :UNRUN_REASONS)

      def self.ids(results)
        results.map { |result| result.poka_yoke.id }
      end

      def self.unrun(fates)
        UNRUN_STATUSES.flat_map do |fate, status|
          results(fates[fate], status, UNRUN_REASONS[fate], static: fate == :static)
        end
      end

      def self.results(red_rabbits, status, reason, static: false)
        red_rabbits.map { |red_rabbit| RedRabbitResult.unrun(red_rabbit, status, reason, static:) }
      end

      def initialize(green_rabbit_test, config)
        @map = (config.ignore_static ? StaticIgnoringMap : Map).new(green_rabbit_test)
        @time_limit = TimeLimit.new(green_rabbit_test, config)
        @fates = Fates.new(@map, BeforeHook.new(green_rabbit_test.files_loaded_before_hook))
      end

      def call(red_rabbits, paths)
        fates = @fates.sort(red_rabbits, paths)
        Events::PlanReady.new(runs: runs(fates[:run]), unrun: Plan.unrun(fates))
      end

      private def runs(red_rabbits)
        red_rabbits.map { |red_rabbit| run(red_rabbit) }
      end

      private def run(red_rabbit)
        id = red_rabbit.id
        poka_yokes = @map.poka_yokes(id)
        SharedKernel::Verification::RedRabbitTest.new(
          red_rabbit:,
          static: @map.static?(id),
          poka_yoke_ids: Plan.ids(poka_yokes),
          controls: Plan.ids(@map.covering(id)),
          timeout_ms: @time_limit.of(poka_yokes)
        )
      end
    end
  end
end
