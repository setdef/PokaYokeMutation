# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process"
require "pym/project_process/bundle_setup_error"
require "pym/project_process/test_runners/minitest_runner"
require "pym/project_process/words"

module PokaYokeMutation
  # What the words of a project process build when Bundler couldn't set up the
  # project's bundle, with a stand-in for the mode.
  class ProjectProcessWordsBundleTest < Minitest::Test
    parallelize_me!

    # A mode that gives back the test runner it was built with.
    class RunnerMode
      def self.build(runner, _details)
        new(runner)
      end

      def initialize(runner)
        @runner = runner
      end

      def call
        @runner
      end
    end

    MODES = { fresh: -> { RunnerMode } }.transform_keys(&:to_s).freeze
    FAILURE = ProjectProcess::BundleSetupError.new("Bundler::GemNotFound: Could not find gem 'shop'")
    private_constant(:MODES, :FAILURE)

    def built(words, failure)
      ProjectProcess::Words.new(words).build(MODES, "/project", failure).call
    end

    def test_the_mode_gets_a_runner_that_raises_what_bundler_raised
      runner = built(%w[fresh /cache minitest {} 0.run 0.results], FAILURE)

      assert_same(FAILURE, assert_raises(ProjectProcess::BundleSetupError) { runner.load_poka_yokes })
    end

    def test_the_recipe_of_the_runner_is_left_unread_then
      runner = built(%w[fresh /cache cucumber {garbled 0.run 0.results], FAILURE)

      assert_same(FAILURE, assert_raises(ProjectProcess::BundleSetupError) { runner.load_poka_yokes })
    end

    def test_the_mode_is_checked_all_the_same
      error = assert_raises(ArgumentError) { built(%w[pool /cache minitest {}], FAILURE) }

      assert_equal('No project process has the mode "pool".', error.message)
    end

    def test_with_no_failure_the_mode_gets_the_test_runner_of_the_recipe
      runner = built(%w[fresh /cache minitest {} 0.run 0.results], nil)

      assert_instance_of(ProjectProcess::TestRunners::MinitestRunner, runner)
    end

    def test_the_entry_point_keeps_nothing_when_the_bundle_is_set_up
      assert_nil(ProjectProcess::BUNDLE_FAILURE)
    end
  end
end
