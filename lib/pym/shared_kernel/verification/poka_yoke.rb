# frozen_string_literal: true

require_relative "../protocol/json_value"
require_relative "location"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class PokaYoke < Data.define(:id, :name, :file, :location)
        include Protocol::JsonValue

        def self.byte_members
          %i[file]
        end

        def self.readers
          { location: -> (value) { value && Location.from_h(value) } }
        end

        # @dynamic id, name, file, location
      end
    end
  end
end
