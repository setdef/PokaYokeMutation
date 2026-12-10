# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class NonExampleFailure < StandardError
          LOADING = "while it loaded the spec files"
          RUNNING = "while it ran the chosen examples"
          MESSAGE = "RSpec reported an error outside any example %<during>s, and wrote it to standard error. " \
            "The rspec command reports a failure for such an error, whatever the examples did, so pym can't tell " \
            "whether your poka-yokes accepted the code."
          public_constant(:LOADING, :RUNNING)
          private_constant(:MESSAGE)

          def self.check(during)
            world = ::RSpec.world
            return unless world.non_example_failure

            world.non_example_failure = false
            raise(self, format(MESSAGE, during:))
          end
        end
      end
    end
  end
end
