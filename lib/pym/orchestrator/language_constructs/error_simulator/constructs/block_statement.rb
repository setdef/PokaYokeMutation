# frozen_string_literal: true

require "prism"
require_relative "../../source_code/bodies"
require_relative "../edit"
require_relative "../sites"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Constructs
          module BlockStatement
            def self.name
              "BlockStatement"
            end

            def self.edits(node, ancestors)
              return [] unless body?(node, ancestors)

              [Edit.over(node.location, "nil")]
            end

            def self.body?(node, ancestors)
              # A class, module, or singleton class body isn't one, and neither is
              # the top level of a file: emptying one removes every method in it, so
              # every poka-yoke that runs it rejects the red rabbit, which then
              # shows nothing about the poka-yokes.
              node.is_a?(Prism::StatementsNode) && SourceCode::Bodies.owner?(ancestors.last) &&
                !unchanged_by_emptying?(node.body) && !guard_pattern?(ancestors)
            end
            private_class_method(:body?)

            def self.guard_pattern?(ancestors)
              # Prism holds the pattern of `in pattern if condition` as the
              # statements of an if, which is the pattern of the in clause.
              clause, guard = ancestors.last(2)
              clause.is_a?(Prism::InNode) && clause.pattern.equal?(guard)
            end
            private_class_method(:guard_pattern?)

            def self.unchanged_by_emptying?(statements)
              # Emptying a body that holds only calls that load code would remove
              # each of them, and pym never makes a red rabbit that removes one.
              nil_only?(statements) || statements.all? { |statement| Sites.left_alone?(statement) }
            end
            private_class_method(:unchanged_by_emptying?)

            def self.nil_only?(statements)
              # A Ruby body that is empty returns nil, so a body that is only nil
              # would give the same program.
              statements.one? && statements.first.is_a?(Prism::NilNode)
            end
            private_class_method(:nil_only?)
          end
        end
      end
    end
  end
end
