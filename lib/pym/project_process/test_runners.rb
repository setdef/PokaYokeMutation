# frozen_string_literal: true

require_relative "../shared_kernel/protocol/test_runner_recipe"
require_relative "test_runners/minitest_runner"
require_relative "test_runners/rspec_runner"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      CLASSES = { minitest: MinitestRunner, rspec: RSpecRunner }.transform_keys(&:to_s).freeze
      private_constant(:CLASSES)
      BY_NAME = SharedKernel::Protocol::TestRunnerRecipe::NAMES
        .then { |names| names.zip(CLASSES.fetch_values(*names)).to_h }
        .freeze
      public_constant(:BY_NAME)
    end
  end
end
