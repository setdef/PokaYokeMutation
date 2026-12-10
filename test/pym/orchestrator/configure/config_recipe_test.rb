# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"

module PokaYokeMutation
  # Checks which keywords a config gives to the test runner that a project
  # process builds: each test runner's own options, and no other's.
  class ConfigRecipeTest < Minitest::Test
    parallelize_me!

    def config(**)
      Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", **)
    end

    def test_the_test_runner_is_built_with_the_files_it_is_given_and_with_no_keyword_when_there_are_none
      recipes = [config(minitest_test_files: ["t/*.rb"]), config].map(&:test_runner_recipe)

      assert_equal([{ files: ["t/*.rb"] }, {}], recipes.map(&:options))
    end

    def test_the_options_of_one_test_runner_reach_no_other
      given = { minitest_test_files: ["t/*.rb"], rspec_test_files: ["s/*.rb"] }
      recipes = %w[rspec minitest].map { |name| config(test_runner: name, **given).test_runner_recipe }

      assert_equal([{ files: ["s/*.rb"] }, { files: ["t/*.rb"] }], recipes.map(&:options))
    end
  end
end
