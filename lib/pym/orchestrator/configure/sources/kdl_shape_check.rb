# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlShapeCheck
          def initialize(node, keys, names)
            @node = node
            @keys = keys
            @names = names
          end

          def to_a
            problem = shape
            problem ? [problem] : []
          end

          private def mention
            @names.mention(@keys)
          end

          private def children_refusal
            "#{mention} takes values, so it can't have children. Write its values after its name."
          end

          private def arguments
            @node.entries.reject(&:name)
          end

          private def shape
            if @names.option(@keys)
              option_shape
            elsif @names.group?(@keys) && arguments.any?
              "#{mention} groups options, so it can't take a value. Write its options inside its braces."
            end
          end

          private def option_shape
            return children_refusal if @node.children

            count = arguments.size
            return if count == 1 || @names.list?(@keys)

            "#{mention} takes one value, but it has #{count.zero? ? 'none' : count}."
          end
        end
      end
    end
  end
end
