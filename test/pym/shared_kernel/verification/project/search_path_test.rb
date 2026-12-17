# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/verification/project/search_path"

module PokaYokeMutation
  # How the PATH that a person started `pym` with reaches the project's
  # processes: the launcher hands it over in a variable of its own, because
  # the app's launcher puts the app's Ruby first on the PATH of the app.
  class SearchPathTest < Minitest::Test
    SearchPath = SharedKernel::Verification::Project::SearchPath
    PATH = "/opt/ruby/bin:/usr/bin"
    private_constant(:SearchPath, :PATH)

    parallelize_me!

    def test_the_launcher_hands_over_the_path_that_it_started_with
      assert_equal({ SearchPath::VARIABLE => PATH }, SearchPath.running(started_with(PATH)))
    end

    def test_the_launcher_hands_over_nothing_when_it_started_with_no_path
      assert_equal({ SearchPath::VARIABLE => nil }, SearchPath.running({}))
    end

    def test_the_orchestrator_reads_back_the_path_that_the_launcher_handed_over
      handed = SearchPath.running(started_with(PATH))

      assert_equal(PATH, SearchPath.of(handed))
    end

    def test_an_environment_without_the_variable_has_no_path_to_hand_to_the_projects_processes
      assert_nil(SearchPath.of(started_with("/app/ruby/bin")))
    end

    def test_an_empty_value_counts_as_no_path
      assert_nil(SearchPath.of({ SearchPath::VARIABLE => "" }))
    end

    def test_a_process_is_started_with_the_path_that_was_handed_over
      assert_equal(started_with(PATH), SearchPath.environment(PATH))
    end

    def test_a_process_is_started_with_the_path_that_it_inherits_when_none_was_handed_over
      assert_empty(SearchPath.environment(nil))
    end

    private def started_with(path)
      { PATH: path }.transform_keys(&:to_s)
    end
  end
end
