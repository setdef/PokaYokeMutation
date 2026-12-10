# frozen_string_literal: true

require "prism"
require_relative "script_guard"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Sites
          LOADERS = %i[require require_relative load autoload].freeze
          private_constant(:LOADERS)

          def self.children(node)
            return [] if type_signature?(node)

            children = node.compact_child_nodes
            left = left_out(node)
            left.empty? ? children : children - left
          end

          def self.left_alone?(node)
            node.is_a?(Prism::CallNode) && loader?(node)
          end

          def self.type_signature?(node)
            node.is_a?(Prism::CallNode) && node.name == :sig && !node.receiver && node.block.is_a?(Prism::BlockNode)
          end

          def self.loader?(call)
            name = call.name
            # autoload is also a method of a module, so it keeps its rule with a
            # receiver. The other three are Kernel methods that a receiver would
            # make some other call.
            LOADERS.include?(name) && (name == :autoload || !call.receiver)
          end

          def self.left_out(node)
            loaded = loader_arguments(node)
            guarded = ScriptGuard.guarded(node)
            loaded ? [loaded, *guarded] : guarded
          end
          private_class_method(:left_out)

          def self.loader_arguments(node)
            node.arguments if node.is_a?(Prism::CallNode) && loader?(node)
          end
          private_class_method(:loader_arguments)
        end
      end
    end
  end
end
