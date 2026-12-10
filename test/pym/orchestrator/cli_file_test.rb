# frozen_string_literal: true

require_relative("../../support/cli_project")

# Checks the configuration file that `pym verify` takes after --config-file,
# and the errors for a command line that Configure can't use.
class CLIFileTest < Minitest::Test
  parallelize_me!

  include CLIProject

  FILE = %(test-runner rspec\nandon 50\nscope "lib/a.rb"\n)
  private_constant(:FILE)

  def test_config_file_names_the_configuration_file
    config = pym("verify", "--config-file=other.kdl", files: { "other.kdl": FILE }).pipeline.config

    assert_equal("rspec", config.test_runner)
  end

  def test_a_second_config_file_takes_the_place_of_the_first
    files = { "other.kdl": FILE, "last.kdl": "test-runner minitest\n" }
    config = pym("verify", "--config-file", "other.kdl", "--config-file", "last.kdl", files:).pipeline.config

    assert_equal("minitest", config.test_runner)
  end

  def test_flags_may_come_after_the_file
    files = { "other.kdl": FILE }
    config = pym("verify", "--config-file", "other.kdl", "--test-runner", "minitest", files:).pipeline.config

    assert_equal("minitest", config.test_runner)
  end

  def test_a_json_or_yaml_file_after_config_file_stops_it_with_status_two_and_says_how_to_write_kdl
    outcomes = %w[other.json other.yml].map { |name| pym("verify", "--config-file", name, files: { name => "{}" }) }

    assert_equal([2, 2], outcomes.map(&:status))
    outcomes.zip(%w[other.json other.yml]) do |outcome, name|
      assert_includes(outcome.err, "pym reads configuration only from KDL files, so it doesn't read #{name}. ")
    end
  end

  def test_a_leftover_stryker_config_json_with_no_kdl_file_stops_it_with_status_two_and_says_how_to_write_kdl
    outcome = pym("verify", files: { "stryker.config.json": "{}" })

    assert_equal(2, outcome.status)
    assert_includes(outcome.err, "so it doesn't read stryker.config.json. ")
    assert_includes(outcome.err, "in .config/pym/config.kdl.")
  end

  def test_a_leftover_stryker_config_json_beside_a_kdl_file_is_left_alone
    config = pym("verify", files: { "stryker.config.json": "{}", ".config/pym/config.kdl": FILE }).pipeline.config

    assert_equal("rspec", config.test_runner)
  end

  def test_text_that_is_not_a_number_is_a_configure_error_that_names_the_flag
    outcome = pym("verify", "--timeout-ms", "soon")

    assert_equal([2, nil], [outcome.status, outcome.pipeline.config])
    assert_includes(
      outcome.err,
      %("--timeout-ms" on the command line takes a number of milliseconds, 0 or more, but its value is "soon")
    )
  end

  def test_a_file_with_a_nul_byte_is_a_configure_error_that_names_the_file
    outcome = pym("verify", "--config-file", "a\0b.kdl")

    assert_equal([2, %(The configuration file "a\\x00b.kdl" has a NUL byte.\n)], [outcome.status, outcome.err])
  end
end
