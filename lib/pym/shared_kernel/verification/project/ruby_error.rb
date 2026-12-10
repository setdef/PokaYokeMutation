# frozen_string_literal: true

require_relative("../../generic/plain_failure")
require_relative("../project")

module PokaYokeMutation
  module SharedKernel
    module Verification
      class Project
        class RubyError < Generic::PlainFailure
          ONE_OF_THE_TWO = "%<set>s is set, but %<unset>s is unset, empty, or only whitespace. " \
            "The two hold the path and the version of the Ruby that runs your project's poka-yokes. " \
            "Set both, or neither."
          NOT_A_PROGRAM = "%<variable>s holds \"%<path>s\", but no executable file is at that path. " \
            "Set it to the path of the Ruby program that runs your project's poka-yokes, " \
            "not a command to look up on the PATH, or unset it and %<other>s."
          private_constant(:ONE_OF_THE_TWO, :NOT_A_PROGRAM)

          def self.one_of_the_two(set:, unset:)
            new(format(ONE_OF_THE_TWO, set:, unset:))
          end

          def self.not_a_program(variable:, path:, other:)
            new(format(NOT_A_PROGRAM, variable:, path:, other:))
          end
        end
      end
    end
  end
end
