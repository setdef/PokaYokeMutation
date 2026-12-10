# frozen_string_literal: true

require_relative("../../../support/rspec_project")

module PokaYokeMutation
  # Which spec files the RSpec adapter loads from the root that it is given
  # patterns in, with small projects loaded into this process, which is not in
  # that root. Each project's groups have descriptions of their own, because
  # every group stays defined here.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class RSpecChoosingFilesTest < Minitest::Test
    include RSpecProject

    PROJECT = {
      "spec/chosen_by_default_spec.rb": "RSpec.describe('ChosenByDefault') { it('runs') { nil } }\n",
      "plugins/cart/spec/in_a_plugin_spec.rb": "RSpec.describe('InAPlugin') { it('runs') { nil } }\n",
    }.freeze
    private_constant(:PROJECT)

    def test_the_files_that_the_patterns_match_in_the_root_are_loaded_in_place_of_the_default_files
      runner = ProjectProcess::TestRunners::RSpecRunner.new(
        minitest_project(PROJECT),
        files: ["plugins/*/spec/*_spec.rb"]
      )

      assert_equal(["InAPlugin runs"], runner.load_poka_yokes.map(&:name))
    end
  end
end
