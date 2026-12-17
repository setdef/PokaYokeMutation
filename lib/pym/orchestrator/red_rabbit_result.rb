# frozen_string_literal: true

require_relative "../shared_kernel/protocol/json_value"
require_relative "../shared_kernel/verification/red_rabbit"
require_relative "../shared_kernel/verification/status"

module PokaYokeMutation
  module Orchestrator
    class RedRabbitResult < Data.define(
      :red_rabbit,
      :status,
      :status_reason,
      :rejected_by,
      :controls,
      :poka_yokes_completed,
      :duration_ms,
      :static
    )
      include SharedKernel::Protocol::JsonValue

      STATUSES = %w[Rejected FalselyAccepted NoControls CompileError RuntimeError Timeout Ignored].freeze
      public_constant(:STATUSES)

      def self.unrun(red_rabbit, status, reason = nil)
        new(
          red_rabbit:,
          status:,
          status_reason: reason,
          rejected_by: [],
          controls: [],
          poka_yokes_completed: nil,
          duration_ms: nil,
          static: false
        )
      end

      def self.unrun_static(red_rabbit, status, reason)
        unrun(red_rabbit, status, reason).with(static: true)
      end

      def self.readers
        { red_rabbit: SharedKernel::Verification::RedRabbit.method(:from_h).to_proc }
      end

      def initialize(status:, **)
        SharedKernel::Verification::Status.check(status, STATUSES, "red rabbit")
        super
      end

      # @dynamic red_rabbit, status, status_reason, rejected_by, controls, poka_yokes_completed, duration_ms, static
    end
  end
end
