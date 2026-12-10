# frozen_string_literal: true

require_relative "../protocol/json_value"

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Position < Data.define(:line, :column)
        include Comparable
        include Protocol::JsonValue

        def <=>(other)
          [line, column] <=> [other.line, other.column]
        end

        # @dynamic line, column
      end
    end
  end
end
