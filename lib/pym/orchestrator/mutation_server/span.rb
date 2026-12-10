# frozen_string_literal: true

require_relative "../../shared_kernel/verification/location"
require_relative "../../shared_kernel/verification/position"
require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      module Span
        SHAPE = 'A "range" or a "location" is an object with "start" and "end", ' \
          'each an object with the whole numbers "line" and "column".'
        private_constant(:SHAPE)

        def self.location(range)
          SharedKernel::Verification::Location.new(position(range, :start), position(range, :end))
        end

        def self.position(range, edge)
          line, column = numbers(range.is_a?(Hash) ? range[edge] : nil)
          SharedKernel::Verification::Position.new(line, column)
        end
        private_class_method(:position)

        def self.numbers(point)
          line, column = point.values_at(:line, :column) if point.is_a?(Hash)
          return [line, column] if line.is_a?(Integer) && column.is_a?(Integer)

          raise(Fault.invalid_params(SHAPE))
        end
        private_class_method(:numbers)
      end
    end
  end
end
