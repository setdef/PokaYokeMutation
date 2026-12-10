# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class Snapshot
          def initialize(example)
            @example = example
            @metadata = example.metadata.dup
          end

          def restore
            # RSpec keeps what a run found on the example, and a skip in an
            # earlier run would skip this one without running its code.
            @example.metadata.replace(@metadata.merge(execution_result: ::RSpec::Core::Example::ExecutionResult.new))
            @example.instance_variable_set(:@exception, nil)
          end
        end
      end
    end
  end
end
