# frozen_string_literal: true

require_relative "../../shared_kernel/generic/plain_failure"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class NoPokaYokeError < SharedKernel::Generic::PlainFailure
        MESSAGE = "pym didn't find a poka-yoke in the green rabbit test, so it has none to run red rabbits " \
          "through. %<cause>s To accept that, and end the verification with status 0 and without a log, turn on " \
          "allow-empty, in the configuration file or with --allow-empty."
        private_constant(:MESSAGE)

        def initialize(cause)
          super(format(MESSAGE, cause:))
        end
      end
    end
  end
end
