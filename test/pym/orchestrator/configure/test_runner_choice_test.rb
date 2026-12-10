# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative("../../../test_helper")
require "pym/orchestrator/configure/test_runner_choice"

module PokaYokeMutation
  # Checks the advice that the error for a project with neither test folder or
  # both ends in, which a command that has no `testRunner` setting words for
  # itself.
  class ConfigureTestRunnerChoiceTest < Minitest::Test
    parallelize_me!

    def test_the_advice_defaults_to_setting_the_option_or_passing_the_flag
      message = refusal_with

      assert_equal(
        "pym can't tell which test runner to use, because the project has neither a test/ nor a spec/ folder. " \
          'Set test-runner to "minitest" or "rspec", in the configuration file or with --test-runner.',
        message
      )
    end

    def test_a_remedy_replaces_the_advice
      assert_equal(
        "pym can't tell which test runner to use, because the project has neither a test/ nor a spec/ folder. Ask.",
        refusal_with(remedy: " Ask.")
      )
    end

    def test_an_empty_remedy_leaves_the_advice_out_and_no_space_after_the_sentence
      assert_equal(
        "pym can't tell which test runner to use, because the project has neither a test/ nor a spec/ folder.",
        refusal_with(remedy: "")
      )
    end

    def test_decided_is_the_test_runner_of_the_one_folder_that_the_project_has
      choices = %w[test spec].map do |folder|
        Dir.mktmpdir do |root|
          FileUtils.mkdir_p(File.join(root, folder))
          Orchestrator::Configure::TestRunnerChoice.new(root).decided
        end
      end

      assert_equal(%w[minitest rspec], choices)
    end

    def test_decided_is_nothing_for_a_project_with_neither_folder_or_both
      both = Dir.mktmpdir do |root|
        %w[test spec].each { |folder| FileUtils.mkdir_p(File.join(root, folder)) }
        Orchestrator::Configure::TestRunnerChoice.new(root).decided
      end
      neither = Dir.mktmpdir { |root| Orchestrator::Configure::TestRunnerChoice.new(root).decided }

      assert_equal([nil, nil], [both, neither])
    end

    private def refusal_with(**options)
      Dir.mktmpdir do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::TestRunnerChoice.new(root, **options).name }
        error.message
      end
    end
  end
end
