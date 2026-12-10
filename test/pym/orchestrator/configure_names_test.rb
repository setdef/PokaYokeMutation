# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

# Checks that Configure refuses an option that doesn't exist, suggests the
# nearest name, and says that a name that groups options isn't one itself.
class ConfigureNamesTest < Minitest::Test
  parallelize_me!

  include ConfigProject

  def test_an_unknown_option_in_a_file_suggests_the_nearest_name
    message = refusal(kdl_config("timeout-m 1000\n"))

    assert_equal('Unknown option "timeout-m" in .config/pym/config.kdl. Did you mean "timeout-ms"?', message)
  end

  def test_an_unknown_option_with_no_near_name_suggests_nothing
    assert_equal(
      'Unknown option "colour" in .config/pym/config.kdl.',
      refusal(kdl_config("colour #true\n"))
    )
  end

  def test_an_unknown_nested_option_suggests_the_nearest_dotted_name
    message = refusal(kdl_config("zone {\n  yelow 10\n}\n"))

    assert_equal('Unknown option "zone.yelow" in .config/pym/config.kdl. Did you mean "zone.yellow"?', message)
  end

  def test_an_unknown_option_on_the_command_line_names_and_suggests_flags
    message = refusal({}, options: { :testRunnr => "rspec" })

    assert_equal('Unknown option "--test-runnr" on the command line. Did you mean "--test-runner"?', message)
  end

  def test_a_name_that_only_starts_like_a_group_is_unknown_and_not_a_group
    message = refusal(kdl_config("zone.re 30\n"))

    assert_equal('Unknown option "zone.re" in .config/pym/config.kdl. Did you mean "zone.red"?', message)
  end

  def test_the_names_of_strykerjs_that_have_lean_names_are_unknown_options_like_any_other
    file = %(mutate\nmutator {\n  excluded-mutations\n}\ndry-run-timeout-minutes 5\n)
    lines = %w[mutate mutator.excluded-mutations dry-run-timeout-minutes].map do |name|
      %(Unknown option "#{name}" in .config/pym/config.kdl.)
    end

    assert_equal(lines.join("\n"), refusal(kdl_config(file)))
  end

  def test_a_name_that_groups_options_says_so_and_lists_them
    message = refusal(kdl_config("zone 10\n"))

    assert_equal(
      %("zone" in .config/pym/config.kdl groups options, so it can't take a value. ) +
        "Write its options inside its braces.",
      message
    )
  end
end
