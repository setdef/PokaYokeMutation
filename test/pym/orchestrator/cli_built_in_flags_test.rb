# frozen_string_literal: true

require_relative("../../support/cli_project")

# Checks that `-h`, `--help`, and `--version`, which every command takes,
# take no value.
class CLIBuiltInFlagsTest < Minitest::Test
  parallelize_me!

  include CLIProject

  def test_a_value_given_to_version_or_to_either_spelling_of_help_is_refused
    %w[--version --help -h].each do |flag|
      outcome = pym("verify", "#{flag}=1")

      assert_equal(
        [2, "", %(The flag #{flag} doesn't take a value. Run "pym help verify" for the flags.\n)],
        [outcome.status, outcome.out, outcome.err],
        flag
      )
    end
  end
end
