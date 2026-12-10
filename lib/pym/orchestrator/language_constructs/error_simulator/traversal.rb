# frozen_string_literal: true

require_relative "sites"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Traversal
          def initialize(tree)
            @tree = tree
            @ancestors = []
          end

          def each(&)
            visit(@tree, &)
          end

          private def visit(node, &)
            yield(node, @ancestors) unless Sites.left_alone?(node)
            @ancestors.push(node)
            Sites.children(node).each { |child| visit(child, &) }
            @ancestors.pop
          end
        end
      end
    end
  end
end
