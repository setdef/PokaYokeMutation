# frozen_string_literal: true

require_relative "../../../shared_kernel/verification/poka_yoke"
require_relative "listener"
require_relative "non_example_failure"
require_relative "selection"
require_relative "snapshot"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class ChosenExample
          attr_reader :poka_yoke

          def self.all_in(group, root)
            tree = group.descendants
            group.descendant_filtered_examples.map { |example| new(example, tree, poka_yoke_of(example, root)) }
          end

          def initialize(example, tree, poka_yoke)
            @top = tree.first
            @poka_yoke = poka_yoke
            @selection = Selection.new(example, tree)
            @snapshot = Snapshot.new(example)
          end

          def run(observer)
            NonExampleFailure.check(NonExampleFailure::RUNNING)
            listener = Listener.new(poka_yoke, observer)
            make_ready
            @top.run(listener.reporter)
            listener.result
          end

          def self.poka_yoke_of(example, root)
            file = root.relative(example.metadata[:absolute_file_path])
            SharedKernel::Verification::PokaYoke.new(
              id: example.id, name: example.full_description, file:, location: nil
            )
          end
          private_class_method(:poka_yoke_of)

          private def make_ready
            @snapshot.restore
            @selection.apply
            # A failure under the project's fail_fast sets it, which would keep
            # every later example from starting. Whether the run goes on is the
            # adapter's to decide.
            ::RSpec.world.wants_to_quit = false
          end

          # @dynamic poka_yoke
        end
      end
    end
  end
end
