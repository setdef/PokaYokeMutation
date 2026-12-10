# frozen_string_literal: true

require_relative("../../shared_kernel/protocol/test_runner_recipe")
require_relative("choice")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Choices
        REPORTER_NAMES = %w[clear-text progress json html dashboard].freeze
        REPORTERS = Choice.new("reporters", "reporter", REPORTER_NAMES)
        TEST_RUNNER_NAMES = SharedKernel::Protocol::TestRunnerRecipe::NAMES
        TEST_RUNNERS = Choice.new("test-runner", "test runner", TEST_RUNNER_NAMES)
        public_constant(:REPORTER_NAMES, :REPORTERS, :TEST_RUNNER_NAMES, :TEST_RUNNERS)
      end
    end
  end
end
