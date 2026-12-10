# frozen_string_literal: true

require_relative("../../../support/project_side_stand_ins")
require "pym/project_process/runtime/green_rabbit_test_poka_yokes"
require_relative("../../../support/testing/observer")

module PokaYokeMutation
  # The poka-yokes of a green rabbit test, with a stand-in test runner and
  # loader, so they run in this process: every poka-yoke once, through the
  # green rabbit test's observer, and then the loading check.
  class GreenRabbitTestPokaYokesTest < Minitest::Test
    parallelize_me!

    include ProjectSideStandIns

    def run_tests(loader, runner = Runner.new)
      found = ProjectProcess::Runtime::GreenRabbitTestPokaYokes.new(
        runner,
        %w[A#test_a B#test_b],
        ProjectProcess::Runtime::Recorder.new,
        loader
      )
        .call(Testing::Observer.new)
      [runner, found]
    end

    def test_the_green_rabbit_test_runs_every_poka_yoke_stopping_at_a_failure_and_then_checks_the_loading
      loader = Loader.new
      runner, found = run_tests(loader)

      assert_equal([[:run, %w[A#test_a B#test_b], true]], runner.calls)
      assert_equal(%w[A#test_a B#test_b], found.results.map { |result| result.poka_yoke.id })
      assert_equal([[[], []], true], [found.buckets.values_at("A#test_a", "B#test_b"), loader.checked])
    end

    def test_the_files_that_the_loading_check_says_loaded_before_the_hook_are_in_what_the_green_rabbit_test_found
      _runner, found = run_tests(Loader.new(nil, ["/app/lib/invoice/version.rb"]))

      assert_equal(["/app/lib/invoice/version.rb"], found.files_loaded_before_hook)
    end

    def test_a_green_rabbit_test_whose_loading_check_found_none_loaded_before_the_hook_found_none
      _runner, found = run_tests(Loader.new)

      assert_empty(found.files_loaded_before_hook)
    end

    def test_what_the_green_rabbit_test_found_holds_the_files_that_the_loader_says_had_loaded
      loader = Loader.new
      _runner, found = run_tests(loader)

      assert_equal(loader.loaded, found.files_loaded)
    end

    def test_what_the_green_rabbit_test_found_holds_the_files_that_the_test_runner_says_it_loaded_with_load_too
      loader = Loader.new
      runner = Runner.new(loaded_files: ["/app/spec/amount_context_spec.rb"])
      _runner, found = run_tests(loader, runner)

      assert_equal([*loader.loaded, "/app/spec/amount_context_spec.rb"], found.files_loaded)
    end

    def test_a_failed_loading_check_is_the_green_rabbit_tests_error
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], nil)

      assert_same(error, assert_raises(ProjectProcess::Runtime::Loader::Error) { run_tests(Loader.new(error)) })
    end
  end
end
