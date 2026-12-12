# frozen_string_literal: true

require "prism"
require_relative "load_time"
require_relative "visibility"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module DefinedName
          CALLS = [*Visibility::NAMES, :undef_method, :remove_method].freeze
          private_constant(:CALLS)

          LISTS = [Prism::ArrayNode, Prism::SplatNode].freeze
          private_constant(:LISTS)

          def self.at?(node, ancestors)
            statement, outer = reader(node, ancestors)
            (statement && outer) ? LoadTime.statement?(statement, outer) : false
          end

          def self.reader(node, ancestors)
            *above, parent = ancestors
            case parent
            when Prism::AliasMethodNode then [parent, above] if parent.old_name.equal?(node)
            when Prism::UndefNode then [parent, above]
            else calling(node, ancestors)
            end
          end
          private_class_method(:reader)

          def self.calling(node, ancestors)
            # private(%i[a b]) and private(*NAMES) take the names in a list.
            arguments, call, *outer = ancestors.reverse_each.drop_while { |each| LISTS.include?(each.class) }
            return unless arguments.is_a?(Prism::ArgumentsNode) && call.is_a?(Prism::CallNode) &&
              named?(call, arguments, node)

            [call, outer.reverse]
          end
          private_class_method(:calling)

          def self.named?(call, arguments, node)
            name = call.name
            (name == :alias_method) ? arguments.arguments[1].equal?(node) : CALLS.include?(name)
          end
          private_class_method(:named?)
        end
      end
    end
  end
end
