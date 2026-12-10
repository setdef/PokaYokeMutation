# frozen_string_literal: true

require_relative("kdl_names")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlNodeCheck
          def initialize(node, keys, names)
            @node = node
            @keys = keys
            @names = names
          end

          def to_a
            [spelling, *annotations, *properties].compact
          end

          private def mention
            @names.mention(@keys)
          end

          private def spelling
            return if KdlNames.kebab_case?(@keys.last)

            nearest = @names.nearest(@keys)
            %(Unknown option #{mention}.#{%( Did you mean "#{nearest}"?) if nearest})
          end

          private def annotations
            [@node.ty, *@node.entries.map(&:ty)].filter_map do |annotation|
              "#{mention} has the type annotation (#{annotation.value}). Remove it." if annotation
            end
          end

          private def properties
            @node.entries.filter_map do |entry|
              property = entry.name
              "#{mention} has the property #{property.value}. Write each value of an option without a name." if property
            end
          end
        end
      end
    end
  end
end
