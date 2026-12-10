# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that Configure refuses a name in `permit` that no
  # language construct has, and lists the valid names.
  class ConfigureLanguageConstructNamesTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    EXCLUDED = '"permit" in .config/pym/config.kdl'
    private_constant(:EXCLUDED)

    def test_an_unknown_construct_name_lists_the_valid_names
      valid = Orchestrator::LanguageConstructs::ErrorSimulator::NAMES.join(", ")
      message = refusal(kdl_config("permit Equality\n"))

      assert_equal(
        "#{EXCLUDED} has an unknown language construct name: Equality. The valid names are #{valid}.",
        message
      )
    end

    def test_several_unknown_construct_names_are_listed_together
      valid = Orchestrator::LanguageConstructs::ErrorSimulator::NAMES.join(", ")
      message = refusal(kdl_config("permit Equality Range\n"))

      assert_equal(
        "#{EXCLUDED} has unknown language construct names: Equality, Range. The valid names are #{valid}.",
        message
      )
    end

    def test_a_construct_name_matches_with_its_letter_case
      assert_match(
        /unknown language construct name: booleanliteral\./,
        refusal(kdl_config("permit booleanliteral\n"))
      )
    end

    def test_the_names_of_every_language_construct_are_valid
      names = Orchestrator::LanguageConstructs::ErrorSimulator::NAMES

      assert_equal(names, configure({}, options: { permit: names }).permit)
    end

    def test_an_unknown_construct_name_on_the_command_line_names_the_flag
      assert_match(
        /\A"--permit" on the command line has an unknown language construct name: Nope\./,
        refusal({}, options: { permit: ["Nope"] })
      )
    end
  end
end
