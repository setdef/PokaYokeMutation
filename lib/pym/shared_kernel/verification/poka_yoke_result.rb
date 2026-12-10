# frozen_string_literal: true

require_relative "../protocol/json_value"
require_relative "poka_yoke"
require_relative "status"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class PokaYokeResult < Data.define(:poka_yoke, :status, :failure_message, :duration_ms)
        include Protocol::JsonValue

        STATUSES = %w[passed failed skipped].freeze
        public_constant(:STATUSES)

        def self.readers
          { poka_yoke: PokaYoke.method(:from_h).to_proc }
        end

        def initialize(status:, **)
          Status.check(status, STATUSES, "poka-yoke")
          super
        end

        # @dynamic poka_yoke, status, failure_message, duration_ms
      end
    end
  end
end
