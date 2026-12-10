# frozen_string_literal: true

require_relative "../shared_kernel/verification/red_rabbit_test"
require_relative "events/plan_ready"
require_relative "plan/before_hook"
require_relative "plan/error"
require_relative "plan/map"
require_relative "plan/time_limit"
require_relative "red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    class Plan
      LOADED_BEFORE_HOOK = "Ruby loaded this file before pym could build its red rabbits into it, as when Bundler " \
        "loads it while it sets up the project's bundle, so pym can't run this red rabbit through your poka-yokes."
      private_constant(:LOADED_BEFORE_HOOK)

      def self.ids(results)
        results.map { |result| result.poka_yoke.id }
      end

      def self.no_controls(red_rabbits)
        red_rabbits.map { |red_rabbit| no_controls_of(red_rabbit) }
      end

      def self.no_controls_of(red_rabbit)
        RedRabbitResult.unrun(red_rabbit, "NoControls")
      end

      def self.loaded_before_hook(red_rabbits)
        red_rabbits.map { |red_rabbit| RedRabbitResult.unrun(red_rabbit, "Ignored", LOADED_BEFORE_HOOK) }
      end

      def initialize(green_rabbit_test, config)
        @map = Map.new(green_rabbit_test)
        @time_limit = TimeLimit.new(green_rabbit_test, config)
        @before_hook = BeforeHook.new(green_rabbit_test.files_loaded_before_hook)
      end

      def call(red_rabbits, paths)
        # A file that loaded before the hook has no switch in it, so a
        # poka-yoke can't run its red rabbits, and Ignored with that reason
        # says more than NoControls would.
        early, rest = @before_hook.split(red_rabbits, paths)
        covered, uncovered = rest.partition { |red_rabbit| @map.poka_yokes(red_rabbit.id).any? }
        Events::PlanReady.new(runs: runs(covered), unrun: Plan.loaded_before_hook(early) + Plan.no_controls(uncovered))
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
