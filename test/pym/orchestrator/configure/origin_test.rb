# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/origin"

module PokaYokeMutation
  # Checks how each origin spells an option's name and null: a KDL file and an
  # answer to a question in kebab-case, and the command line as a flag.
  class ConfigureOriginTest < Minitest::Test
    Configure = Orchestrator::Configure
    private_constant(:Configure)

    parallelize_me!

    NAMES = %w[timeoutMS dashboard.reportType minitest.testFiles zone.yellow].freeze
    private_constant(:NAMES)

    def test_a_kdl_file_spells_a_name_in_kebab_case_with_its_dots
      assert_equal(
        %w[timeout-ms dashboard.report-type minitest.test-files zone.yellow],
        NAMES.map { |name| Configure::Origin.kdl("config.kdl").spell(name) }
      )
    end

    def test_a_kdl_file_spells_a_name_in_kebab_case_as_it_is
      assert_equal("green-rabbit-test", Configure::Origin.kdl("config.kdl").spell("green-rabbit-test"))
    end

    def test_an_answer_to_a_question_spells_a_name_as_a_kdl_file_does
      assert_equal(
        %w[timeout-ms dashboard.report-type minitest.test-files zone.yellow],
        NAMES.map { |name| Configure::Origin.answer("your answer").spell(name) }
      )
    end

    def test_the_command_line_spells_a_name_as_a_flag
      assert_equal("--dashboard.report-type", Configure::Origin.flags.spell("dashboard.reportType"))
    end

    def test_a_kdl_file_mentions_an_option_by_its_name_in_the_file
      assert_equal(%("timeout-ms" in config.kdl), Configure::Origin.kdl("config.kdl").mention("timeoutMS"))
    end

    def test_each_origin_writes_null_as_its_file_or_the_command_line_does
      assert_equal(
        ["null", "#null", "none"],
        [Configure::Origin.answer("your answer"), Configure::Origin.kdl("config.kdl"), Configure::Origin.flags]
          .map(&:null)
      )
    end
  end
end
