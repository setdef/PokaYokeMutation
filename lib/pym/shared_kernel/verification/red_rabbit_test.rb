# frozen_string_literal: true

require_relative "../protocol/json_value"
require_relative "red_rabbit"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class RedRabbitTest < Data.define(:red_rabbit, :static, :poka_yoke_ids, :controls, :timeout_ms, :hit_limit)
        include Protocol::JsonValue

        def self.readers
          { red_rabbit: RedRabbit.method(:from_h).to_proc }
        end

        def initialize(hit_limit: nil, **)
          super
        end

        def red_rabbit_id
          red_rabbit.id
        end

        def relay_key
          { red_rabbit: red_rabbit.id }.transform_keys(&:to_s)
        end

        # @dynamic red_rabbit, static, poka_yoke_ids, controls, timeout_ms, hit_limit
      end
    end
  end
end
