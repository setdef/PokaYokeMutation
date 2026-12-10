# frozen_string_literal: true

require_relative("entry")
require_relative("kdl_node_check")
require_relative("kdl_pattern_check")
require_relative("kdl_shape_check")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlNode
          CONVERSIONS = {
            is_string: :as_string,
            is_integer: :as_integer,
            is_float: :as_float,
            is_bool: :as_bool,
          }.freeze
          private_constant(:CONVERSIONS)

          def self.plain(value)
            _, conversion = CONVERSIONS.find { |type, _| value.public_send(type) }
            conversion ? value.public_send(conversion) : nil
          end

          def initialize(node, parents, names)
            @node = node
            @keys = [*parents, node.name.value]
            @names = names
            @children = (node.children&.nodes || []).map { |child| KdlNode.new(child, @keys, names) }
          end

          def problems
            checks = [KdlNodeCheck, KdlShapeCheck, KdlPatternCheck]
            own = checks.flat_map { |check| check.new(@node, @keys, @names).to_a }
            own + @children.flat_map(&:problems)
          end

          def entries
            return @children.flat_map(&:entries) if @names.group?(@keys) || @children.any?

            [Entry.new(@names.keys_of(@keys), value)]
          end

          private def value
            # KdlEntries reads the entries of nodes whose checks found nothing
            # wrong, and a property is wrong, so every entry is an argument.
            given = @node.entries.map { |entry| KdlNode.plain(entry.value) }
            return given if @names.list?(@keys)

            (given.size == 1) ? given.first : given
          end
        end
      end
    end
  end
end
