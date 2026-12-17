# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation"
require "pym/shared_kernel/protocol/test_runner_recipe"

module PokaYokeMutation
  # How the orchestrator hands the test runner's recipe to the project
  # processes it starts, with a stand-in for Process, on every system.
  class LaunchOptionsTest < Minitest::Test
    Isolation = Orchestrator::Isolation
    private_constant(:Isolation)

    parallelize_me!

    include IsolationStandIns

    RECIPE = SharedKernel::Protocol::TestRunnerRecipe.new("minitest", { files: ["plugins/*/test/*_test.rb"] })
    WORD = '{"files":["plugins/*/test/*_test.rb"]}'
    # A Ruby that isn't the one that runs the suite, as the project's can be.
    RUBY = "/opt/project-ruby/bin/ruby"
    PROGRAM = Isolation::Program.new(ruby: RUBY, search_path: nil)
    private_constant(:RECIPE, :RUBY, :WORD, :PROGRAM)

    def setup
      super
      @process = FakeProcess.new
    end

    def spawned_argv
      _, _environment, *argv, _options = own_spawn(@process)
      argv
    end

    def words_from(mode)
      argv = spawned_argv
      at = argv.index(mode) or flunk("The mode #{mode.inspect} isn't among the arguments #{argv.inspect}.")
      argv.drop(at).first(4)
    end

    def test_the_parent_gets_the_options_as_one_word_of_json_after_the_runners_name
      parent = Isolation::ParentLaunch.new("/cache", "/project", stand_in_host(@process)).call(RECIPE)

      assert_equal(["fork-parent", "/cache", "minitest", WORD], words_from("fork-parent"))
    ensure
      parent&.stop
    end

    def test_a_fresh_process_gets_the_options_as_one_word_of_json_after_the_runners_name
      fresh = Isolation::FreshRun.judged(sample_run(7, static: true), Isolation::FreshFolder.made, 0) { nil }
      fresh.launch(Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(@process)), RECIPE)

      assert_equal(["fresh", "/cache", "minitest", WORD], words_from("fresh"))
    ensure
      fresh&.stop
    end

    def test_the_parent_starts_with_the_ruby_it_is_given
      parent = Isolation::ParentLaunch.new(
        "/cache",
        "/project",
        stand_in_host(@process),
        program: PROGRAM
      ).call(RECIPE)

      assert_equal(RUBY, spawned_argv.first)
    ensure
      parent&.stop
    end

    def test_a_fresh_process_starts_with_the_ruby_it_is_given
      fresh = Isolation::FreshRun.judged(sample_run(7, static: true), Isolation::FreshFolder.made, 0) { nil }
      fresh.launch(
        Isolation::FreshLaunch.new("/cache", "/project", stand_in_host(@process), program: PROGRAM), RECIPE
      )

      assert_equal(RUBY, spawned_argv.first)
    ensure
      fresh&.stop
    end

    def test_a_process_ahead_of_its_run_starts_with_the_ruby_it_is_given
      ahead = Isolation::FreshRun.judged(sample_run(7), Isolation::FreshFolder.made, 0) { nil }
      ahead.launch(
        Isolation::AheadLaunch.new("/cache", "/project", stand_in_host(@process), program: PROGRAM), RECIPE
      )

      assert_equal(RUBY, spawned_argv.first)
    ensure
      ahead&.stop
    end

    def test_the_green_rabbit_tests_process_where_processes_start_ahead_starts_with_the_ruby_it_is_given
      host = stand_in_host(@process)
      launch = Isolation::AheadLaunch.new("/cache", "/project", host, program: PROGRAM).for_green_rabbit_test
      green_rabbit_test = Isolation::FreshRun.judged(sample_run(8), Isolation::FreshFolder.made, 0) { nil }
      green_rabbit_test.launch(launch, RECIPE)

      assert_equal(RUBY, spawned_argv.first)
    ensure
      green_rabbit_test&.stop
    end
  end
end
