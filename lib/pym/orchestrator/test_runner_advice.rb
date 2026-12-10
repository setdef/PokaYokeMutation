# frozen_string_literal: true

require_relative "../shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  module Orchestrator
    module TestRunnerAdvice
      NO_POKA_YOKE_CAUSE = "Your poka-yokes may not be where the test runner looks for them: check where it looks, " \
        "and with which options."
      SLOW_LOAD_ADVICE = "Check whether the code in the files that the test runner loads first waits for anything " \
        "while Ruby loads them."
      NO_POKA_YOKE_CAUSES = {
        minitest: "The likeliest cause is a pattern in minitest.test-files that doesn't match any file: " \
          "check the patterns.",
        rspec: "The likeliest cause is a pattern in rspec.test-files that doesn't match any spec file, " \
          "an option in .rspec, .rspec-local, ~/.rspec, or SPEC_OPTS under which RSpec doesn't find an example to " \
          "run, or a spec folder without spec files: check the patterns, and run the rspec command from the " \
          "project's root to see which examples it finds.",
      }.transform_keys(&:to_s).freeze
      SLOW_LOAD_ADVICES = {
        minitest: "Check whether the code in the test helper, " \
          "#{SharedKernel::Protocol::TestRunnerRecipe::MINITEST_HELPER}, waits for anything while Ruby loads it.",
        rspec: "Check whether the code in the files that .rspec lists after --require, such as " \
          "spec/spec_helper.rb, and in the spec files waits for anything while Ruby loads them.",
      }.transform_keys(&:to_s).freeze
      public_constant(:NO_POKA_YOKE_CAUSE, :SLOW_LOAD_ADVICE, :NO_POKA_YOKE_CAUSES, :SLOW_LOAD_ADVICES)

      def self.no_poka_yoke_cause(name)
        NO_POKA_YOKE_CAUSES.fetch(name, NO_POKA_YOKE_CAUSE)
      end

      def self.slow_load_advice(name)
        SLOW_LOAD_ADVICES.fetch(name, SLOW_LOAD_ADVICE)
      end
    end
  end
end
