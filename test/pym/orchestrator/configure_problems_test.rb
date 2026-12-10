# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that Configure reports every problem of the file and the command line
# together, before it chooses anything.
class ConfigureProblemsTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  CONCURRENCY = 'a whole number of 1 or more, or a percentage of the processors such as "50%"'
  private_constant(:CONCURRENCY)

  FILE = { ".config/pym/config.kdl": %(timeout-m 1\nconcurrency 0\nscope "../x/**/*.rb"\n) }.freeze
  EXPECTED = [
    'Unknown option "timeout-m" in .config/pym/config.kdl. Did you mean "timeout-ms"?',
    %("concurrency" in .config/pym/config.kdl takes #{CONCURRENCY}, but its value is 0.),
    %("scope" in .config/pym/config.kdl has the pattern "../x/**/*.rb", which is outside the project's root.),
    '"--allow-empty" on the command line takes true or false, but its value is 1.',
  ].freeze
  private_constant(:FILE, :EXPECTED)

  def test_every_problem_is_reported_one_to_a_line_before_anything_runs
    message = refusal(FILE, options: { allowEmpty: 1 })

    assert_equal(EXPECTED, message.lines.map(&:chomp))
  end

  def test_a_value_of_the_wrong_type_is_not_checked_for_its_content
    options = { scope: "../x.rb", permit: "Nope" }

    assert_equal(2, refusal({}, options:).lines.count)
  end

  def test_every_problem_of_one_option_is_reported_one_to_a_line
    nul = "b\0".inspect

    assert_equal(
      [
        %("--scope" on the command line has the pattern #{nul}, which holds a NUL byte, and no file name can.),
        %("--scope" on the command line has the pattern "../a", which is outside the project's root.),
      ],
      refusal({}, options: { scope: ["../a", "b\0"] }).lines.map(&:chomp)
    )
  end

  def test_a_wrong_value_in_the_file_is_an_error_even_when_the_command_line_replaces_it
    message = refusal(kdl_config("concurrency 0\n"), options: { :concurrency => 2 })

    assert_match(%r{\A"concurrency" in \.config/pym/config\.kdl takes }, message)
  end

  def test_the_problems_are_found_before_a_test_runner_is_chosen
    message = refusal_exactly(kdl_config("colour #true\n"))

    assert_equal('Unknown option "colour" in .config/pym/config.kdl.', message)
  end
end
