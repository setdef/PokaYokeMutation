# frozen_string_literal: true

require "minitest/mock"
require_relative("../../../support/minitest_project")

module PokaYokeMutation
  # What loading the tests of a project does to this process, and which files
  # and classes it takes, with small projects loaded into this process. Each
  # project's classes have names of their own, because every class stays
  # defined here.
  #
  # This class runs serially because its tests replace `PokaYokeMutation::ProjectProcess::TestRunners::MinitestRunner::Catalog.loaded?`,
  # which every thread shares, and its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestLoadingTest < Minitest::Test
    include MinitestProject

    CROSSED = {
      "test/test_b.rb": "class CrossedBTest < Minitest::Test; def test_b = pass; end\n",
      "test/a_test.rb": "class CrossedATest < Minitest::Test; def test_a = pass; end\n",
    }.freeze
    PRECEDENCE = {
      "lib/precedence_probe.rb": "(module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:project)\n",
      "test/precedence_test.rb": "require \"precedence_probe\"\n",
    }.freeze
    UNDUPLICATED = { "test/unduplicated_test.rb": "class UnduplicatedTest < Minitest::Test; end\n" }.freeze
    SEEDLESS = { "test/seed_set_test.rb": "class SeedSetTest < Minitest::Test; end\n" }.freeze
    SEEDED = { "test/seed_kept_test.rb": "class SeedKeptTest < Minitest::Test; end\n" }.freeze
    private_constant(:CROSSED, :PRECEDENCE, :SEEDED, :SEEDLESS, :UNDUPLICATED)

    def test_files_that_two_patterns_match_load_in_the_order_of_their_paths_across_the_patterns
      ids = loaded(CROSSED).load_poka_yokes.map(&:id).grep(/\ACrossed/)

      assert_equal(%w[CrossedATest#test_a CrossedBTest#test_b], ids)
    end

    def test_a_project_file_that_shares_its_name_with_one_further_along_the_load_path_wins
      decoy = folder
      probe = "(module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:decoy)\n"
      File.write(File.join(decoy, "precedence_probe.rb"), probe)
      $LOAD_PATH.push(decoy)
      Testing::SampleRuns.take
      loaded(PRECEDENCE)

      assert_equal([:project], Testing::SampleRuns.take)
    ensure
      $LOAD_PATH.delete(decoy)
      $LOADED_FEATURES.delete_if { |feature| feature.end_with?("/precedence_probe.rb") }
    end

    def test_a_lib_that_is_already_on_the_load_path_is_not_put_there_again
      root = minitest_project(UNDUPLICATED)
      lib = File.expand_path("lib", root)
      $LOAD_PATH.push(lib)
      ProjectProcess::TestRunners::MinitestRunner.new(root, libs: ["lib"]).load_poka_yokes

      assert_equal(1, $LOAD_PATH.count(lib))
    ensure
      $LOAD_PATH.delete(lib)
    end

    def test_minitests_seed_is_kept_when_the_project_set_one
      seed = Minitest.seed
      # Not 0, so that a seed the adapter fixes shows whatever the order of the tests.
      Minitest.seed = 4242
      loaded(SEEDED)

      assert_equal(4242, Minitest.seed)
    ensure
      Minitest.seed = seed
    end

    def test_a_project_whose_files_never_load_minitest_lists_no_poka_yoke
      runner = ProjectProcess::TestRunners::MinitestRunner.new(minitest_project(UNDUPLICATED))
      # Minitest is loaded in this process, so the project's files can't leave it out.
      listed = ProjectProcess::TestRunners::MinitestRunner::Catalog.stub(:loaded?, false) { runner.load_poka_yokes }

      assert_empty(listed)
    end

    def test_minitests_seed_is_fixed_when_no_project_set_one
      seed = Minitest.seed
      Minitest.seed = nil
      loaded(SEEDLESS)

      assert_equal(0, Minitest.seed)
    ensure
      Minitest.seed = seed
    end
  end
end
