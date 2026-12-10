# frozen_string_literal: true

require_relative "../protocol/json_value"
require_relative "position"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Location < Data.define(:start, :end)
        include Protocol::JsonValue

        def self.readers
          position = Position.method(:from_h).to_proc
          { start: position, end: position }
        end

        def contains?(other)
          start <= other.start && other.end <= self.end
        end

        # @dynamic start, end
      end
    end
  end
end
