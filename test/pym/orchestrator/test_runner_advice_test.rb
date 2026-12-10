# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/test_runner_advice"
require "pym/project_process/test_runners/minitest_runner"

module PokaYokeMutation
  # Checks the messages that tell a person what to check about their test
  # runner, so that a project with one test runner isn't told about another.
  class TestRunnerAdviceTest < Minitest::Test
    parallelize_me!

    def test_a_minitest_project_is_told_that_a_pattern_of_minitest_test_files_may_match_nothing
      assert_equal(
        "The likeliest cause is a pattern in minitest.test-files that doesn't match any file: check the patterns.",
        Orchestrator::TestRunnerAdvice.no_poka_yoke_cause("minitest")
      )
    end

    def test_an_rspec_project_is_told_what_the_rspec_runner_reads_and_not_the_minitest_option
      cause = Orchestrator::TestRunnerAdvice.no_poka_yoke_cause("rspec")

      assert_match(/likeliest.* in rspec\.test-files.*\.rspec.*SPEC_OPTS.*spec folder/m, cause)
      refute_match(/minitest/, cause)
    end

    def test_a_test_runner_with_no_cause_of_its_own_gets_one_that_is_true_for_any_test_runner
      assert_equal(
        "Your poka-yokes may not be where the test runner looks for them: check where it looks, and with which " \
          "options.",
        Orchestrator::TestRunnerAdvice.no_poka_yoke_cause("cucumber")
      )
    end

    def test_a_minitest_project_is_told_to_check_the_test_helper_that_the_runner_loads
      assert_equal(
        "Check whether the code in the test helper, " \
          "#{SharedKernel::Protocol::TestRunnerRecipe::MINITEST_HELPER}, waits for anything while Ruby loads it.",
        Orchestrator::TestRunnerAdvice.slow_load_advice("minitest")
      )
    end

    def test_an_rspec_project_is_told_nothing_of_the_minitest_helper
      assert_equal(
        "Check whether the code in the files that .rspec lists after --require, such as spec/spec_helper.rb, " \
          "and in the spec files waits for anything while Ruby loads them.",
        Orchestrator::TestRunnerAdvice.slow_load_advice("rspec")
      )
    end

    def test_a_test_runner_with_no_advice_of_its_own_gets_advice_that_holds_for_any_test_runner
      assert_equal(
        "Check whether the code in the files that the test runner loads first waits for anything while Ruby " \
          "loads them.",
        Orchestrator::TestRunnerAdvice.slow_load_advice("other")
      )
    end
  end
end
