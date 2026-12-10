# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module KdlValues
        SHOW = -> (value) { show(value) }
        public_constant(:SHOW)

        def self.show(value)
          case value
          when Array then list(value)
          when Float then number(value)
          else written(value.inspect)
          end
        end

        def self.written(inspected)
          %w[true false nil].include?(inspected) ? "##{inspected.sub('nil', 'null')}" : inspected
        end

        def self.list(values)
          shown = values.map { |item| show(item) }
          shown.join(" ")
        end

        def self.number(value)
          return value.to_s if value.finite?
          return "#nan" if value.nan?

          value.positive? ? "#inf" : "#-inf"
        end
        private_class_method(:written, :list, :number)
      end
    end
  end
end
