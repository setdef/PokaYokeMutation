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
          BY_HAND = "set PYM_PROJECT_RUBY to its path and PYM_PROJECT_RUBY_VERSION to its version."
          NOT_FOUND = "pym can't run your project's poka-yokes, because there is no `ruby` on the PATH. " \
            "Put the Ruby that runs them on the PATH, or #{BY_HAND}".freeze
          NO_ANSWER = "pym can't run your project's poka-yokes, because the `ruby` on the PATH fails in your " \
            "project's folder. Run `ruby --version` there until it prints a version, or #{BY_HAND}".freeze
          private_constant(:ONE_OF_THE_TWO, :NOT_A_PROGRAM, :BY_HAND, :NOT_FOUND, :NO_ANSWER)

          def self.one_of_the_two(set:, unset:)
            new(format(ONE_OF_THE_TWO, set:, unset:))
          end

          def self.not_a_program(variable:, path:, other:)
            new(format(NOT_A_PROGRAM, variable:, path:, other:))
          end

          def self.not_found
            new(NOT_FOUND)
          end

          def self.no_answer(said)
            new([NO_ANSWER, *said.lines(chomp: true)].join("\n"))
          end
        end
      end
    end
  end
end
