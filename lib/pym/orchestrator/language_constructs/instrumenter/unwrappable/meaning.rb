# frozen_string_literal: true

require "prism"
require_relative "../conditional"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Unwrappable
          module Meaning
            def self.at?(node, parent, grandparent)
              matched_with_captures?(node, grandparent) || self_receiver?(node, parent) ||
                loop_body?(node, grandparent) || loop_statements?(node, parent) || Conditional.at?(node, parent)
            end

            def self.matched_with_captures?(node, grandparent)
              # A regexp literal with named captures on the left of =~ declares its
              # captures as local variables only while it stays a literal there.
              node.is_a?(Prism::RegularExpressionNode) && grandparent.is_a?(Prism::MatchWriteNode)
            end
            private_class_method(:matched_with_captures?)

            def self.self_receiver?(node, parent)
              # Ruby calls a private method through a receiver only when the
              # receiver is the keyword self itself, and not an expression whose
              # value is self.
              return false unless node.is_a?(Prism::SelfNode)

              case parent
              when Prism::CallAndWriteNode, Prism::CallNode, Prism::CallOperatorWriteNode, Prism::CallOrWriteNode,
                   Prism::CallTargetNode, Prism::IndexAndWriteNode, Prism::IndexOperatorWriteNode,
                   Prism::IndexOrWriteNode, Prism::IndexTargetNode

                parent.receiver.equal?(node)
              else false
              end
            end
            private_class_method(:self_receiver?)

            def self.loop_body?(node, grandparent)
              # Ruby runs the body of begin ... end while once before it tests the
              # condition, and a wrapped begin ... end makes an ordinary modifier
              # loop, which tests first.
              node.is_a?(Prism::BeginNode) && begin_modifier?(grandparent)
            end
            private_class_method(:loop_body?)

            def self.loop_statements?(node, parent)
              # The loop's statements hold its begin ... end, and wrapped, they
              # make an ordinary modifier loop too.
              node.is_a?(Prism::StatementsNode) && begin_modifier?(parent)
            end
            private_class_method(:loop_statements?)

            def self.begin_modifier?(loop)
              case loop
              when Prism::UntilNode, Prism::WhileNode then loop.begin_modifier?
              else false
              end
            end
            private_class_method(:begin_modifier?)
          end
        end
      end
    end
  end
end
