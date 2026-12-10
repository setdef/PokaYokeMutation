# frozen_string_literal: true

require_relative "../../shared_kernel/verification/red_rabbit_test"
require_relative "../red_rabbit_result"

module PokaYokeMutation
  module Orchestrator
    module Events
      class PlanReady < Data.define(:runs, :unrun, :reused)
        def initialize(runs:, unrun:, reused: [])
          super
        end

        def running
          runs.reject { |run| reused.include?(run.red_rabbit_id) }
        end

        # @dynamic runs, unrun, reused
      end
    end
  end
end
