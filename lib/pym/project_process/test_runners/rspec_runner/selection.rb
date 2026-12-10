# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class Selection
          def initialize(example, tree)
            @example = example
            @tree = tree
          end

          def apply
            # Each group in the tree then runs this example alone, and runs its
            # context hooks only when the example is inside it. A group
            # remembers what its descendants hold, so each forgets.
            filtered = ::RSpec.world.filtered_examples
            @tree.each do |group|
              filtered[group] = examples_in(group)
              group.reset_memoized
            end
          end

          private def examples_in(group)
            group.equal?(@example.example_group) ? [@example] : []
          end
        end
      end
    end
  end
end
