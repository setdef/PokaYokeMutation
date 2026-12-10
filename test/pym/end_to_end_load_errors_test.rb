# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on projects whose poka-yokes raise while
# they load, or evaluate the text of a file in scope, which runs the file
# without its red rabbits. The project's code is at fault, not `pym`, so `pym`
# stops with status 2, says what went wrong, and writes no bug report.
class EndToEndLoadErrorsTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  FAILED = "The project's poka-yokes failed to load"
  private_constant(:FAILED)

  def test_a_test_helper_that_raises_stops_the_run_with_what_it_raised_and_the_end_of_its_standard_error
    outcome = run_in_copy("helper_raises_project")

    assert_failed_to_load(outcome, "JSON::ParserError: duplicate key", "Reading settings.json")
  end

  def test_a_bundler_require_that_fails_stops_the_run_with_what_it_raised
    # The fixture has a bundle of its own, with no lockfile, and the gate's
    # BUNDLE_FROZEN=true would stop it before it reached the gem that fails.
    outcome = run_in_copy("bundle_require_fails_project", env: { BUNDLE_FROZEN: "false", BUNDLE_PATH: gems_folder })

    assert_failed_to_load(outcome, "Bundler::GemRequireError: There was an error while trying to load the gem")
  end

  def test_a_test_files_pattern_that_matches_a_folder_stops_the_run_as_a_poka_yoke_that_failed_to_load
    outcome = run_in_copy("sample_project", "--minitest.test-files", "test")

    assert_failed_to_load(outcome, "LoadError: cannot load such file")
  end

  def test_an_rspec_test_files_pattern_that_matches_a_folder_stops_the_run_as_a_poka_yoke_that_failed_to_load
    outcome = run_in_copy(%w[sample_project sample_rspec_project], "--rspec.test-files", "spec")

    assert_failed_to_load(outcome, "LoadError: cannot load such file")
  end

  # A green rabbit test's process that ran an instrumented file's original code
  # fails the green rabbit test, so no red rabbit of that file is reported with
  # no controls.
  def test_a_poka_yoke_that_evaluates_the_text_of_a_file_in_scope_stops_the_run_and_names_the_file
    outcome = run_in_copy("evaluated_project")
    listed = %r{because code evaluated their text .*\R  .*lib/discount\.rb, evaluated at .*test/discount_test\.rb:9\R}

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_match(listed, outcome.err)
    refute_bug_report(outcome.err)
  end

  def assert_failed_to_load(outcome, *parts)
    assert_equal([2, ""], [outcome.status, outcome.out])
    [FAILED, *parts].each { |part| assert_includes(outcome.err, part) }
    refute_bug_report(outcome.err)
  end
end
