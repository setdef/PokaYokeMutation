# frozen_string_literal: true

require_relative("../test_helper")
require "prism"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # Helpers for the unit tests of the errors of one language construct. The
  # test class defines +construct_errors+, and the helpers ask it for its edits
  # at every node of a source, in the order of the tree.
  module ::ConstructErrorsCase
    RedRabbit = SharedKernel::Verification::RedRabbit
    private_constant(:RedRabbit)

    def edits(source)
      nodes_of(Prism.parse(source).value).flat_map { |node, ancestors| construct_errors.edits(node, ancestors) }
    end

    def replacements(source)
      edits(source).map(&:replacement)
    end

    def changed(source)
      edits(source).map do |edit|
        RedRabbit.new(id: 0, file: "a.rb", construct_name: construct_errors.name, **edit.to_h).edit(source)
      end
    end

    def nodes_of(tree, ancestors = [])
      below = [*ancestors, tree]
      [[tree, ancestors], *tree.compact_child_nodes.flat_map { |child| nodes_of(child, below) }]
    end
  end
end
