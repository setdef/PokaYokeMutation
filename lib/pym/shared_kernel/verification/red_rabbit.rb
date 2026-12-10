# frozen_string_literal: true

require_relative "../protocol/json_value"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class RedRabbit < Data.define(:id, :file, :construct_name, :start_offset, :end_offset, :replacement, :description)
        include Protocol::JsonValue

        def self.byte_members
          %i[file replacement]
        end

        def initialize(description: nil, **)
          super
        end

        def edit(text, offset = 0)
          bytes = text.b
          "#{bytes.byteslice(0, start_offset - offset)}#{replacement.b}#{bytes.byteslice((end_offset - offset)..)}".b
        end

        def inside?(span)
          span.start_offset <= start_offset && end_offset <= span.end_offset
        end

        def covers?(span)
          start_offset <= span.start_offset && span.end_offset <= end_offset
        end

        def location_in(text)
          text.location(start_offset, end_offset)
        end

        # @dynamic id, file, construct_name, start_offset, end_offset, replacement, description
      end
    end
  end
end
