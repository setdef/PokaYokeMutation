# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on a project whose `minitest.testFiles`
# matches no file, or whose test folder is empty, so that its green rabbit test finds no poka-yoke.
class EndToEndNoTestsTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  NO_FILE = %w[--minitest.test-files no_such_folder/*_test.rb].freeze
  EMPTY_TESTS = { "lib/a.rb": "A = 1\n" }.freeze
  private_constant(:NO_FILE, :EMPTY_TESTS)

  def stopped
    shared_run("sample_project", *NO_FILE, "--reporters", "json")
  end

  def allowed
    flags = %w[--allow-empty --reporters clear-text,json --andon 20]
    shared_run("sample_project", *NO_FILE, *flags)
  end

  def test_a_run_whose_green_rabbit_test_finds_no_poka_yoke_stops_with_status_two_and_writes_no_report
    assert_stopped(stopped)
  end

  def test_the_error_names_the_option_that_chooses_the_poka_yokes_and_the_option_that_lets_the_run_go_on
    assert_message(stopped)
  end

  def test_a_run_of_the_rspec_test_runner_whose_spec_files_pattern_matches_no_file_stops_naming_that_option
    outcome = run_in_copy(%w[sample_project sample_rspec_project], "--rspec.test-files", "no_such_folder/*_spec.rb")

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_match(/didn't find a poka-yoke.*rspec\.test-files.*--allow-empty/m, outcome.err)
  end

  def test_a_run_on_a_project_with_an_empty_test_folder_and_no_helper_stops_for_no_poka_yoke_not_for_a_load_error
    outcome = run_with_empty_test_folder

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_message(outcome)
    refute_match(/failed to load|NameError/, outcome.err)
  end

  def test_a_run_with_allow_empty_on_a_project_with_an_empty_test_folder_and_no_helper_ends_with_status_zero
    outcome = run_with_empty_test_folder("--allow-empty")

    assert_equal(0, outcome.status)
    assert_one_line_that_says_no_red_rabbit_was_tested(outcome)
  end

  def test_a_run_with_allow_empty_runs_no_red_rabbit_through_the_poka_yokes_and_writes_no_report
    outcome = allowed

    assert_equal(0, outcome.status)
    assert_nothing_reported(outcome)
  end

  def test_a_run_with_allow_empty_writes_one_line_to_standard_error_that_says_no_red_rabbit_ran_through_the_poka_yokes
    outcome = allowed

    assert_equal(0, outcome.status)
    assert_one_line_that_says_no_red_rabbit_was_tested(outcome)
  end

  def test_a_run_with_allow_empty_and_a_log_level_above_info_writes_nothing_to_standard_error
    outcome = run_in_copy("sample_project", *NO_FILE, "--allow-empty", "--log-level", "warn")

    assert_equal([0, ""], [outcome.status, outcome.err])
  end

  def test_a_run_with_allow_empty_has_no_miss_rate_for_andon_to_judge
    assert_equal(0, allowed.status)
  end

  private def run_with_empty_test_folder(*flags)
    run_in_copy(EMPTY_TESTS, *flags) { |root| FileUtils.mkdir_p(File.join(root, "test")) }
  end

  private def assert_stopped(outcome)
    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_nil(outcome.report)
  end

  private def assert_message(outcome)
    assert_match(/didn't find a poka-yoke.*minitest\.test-files.*--allow-empty/m, outcome.err)
    refute_bug_report(outcome.err)
  end

  private def assert_one_line_that_says_no_red_rabbit_was_tested(outcome)
    assert_match(/\Apym didn't find a poka-yoke in the green rabbit test\. .*writing a log\.\n\z/, outcome.err)
  end

  private def assert_nothing_reported(outcome)
    assert_empty(outcome.out)
    assert_nil(outcome.report)
  end
end
