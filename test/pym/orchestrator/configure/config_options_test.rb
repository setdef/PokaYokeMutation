# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/cli/usage/flags"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"
require "pym/orchestrator/configure/types"

module PokaYokeMutation
  # Checks that Orchestrator::Configure::Config::OPTIONS is the one list of option names: each other
  # table of options names the same options, and a new option goes into each.
  class ConfigOptionsTest < Minitest::Test
    parallelize_me!

    DOCUMENT = File.expand_path("../../../../docs/reference/pym-config-kdl.md", __dir__)
    COMPUTED_DEFAULTS = %i[scope test_runner concurrency].freeze
    private_constant(:DOCUMENT, :COMPUTED_DEFAULTS)

    def names
      Orchestrator::Configure::Config::OPTIONS.keys
    end

    def fields
      Orchestrator::Configure::Config::OPTIONS.values
    end

    def test_every_option_is_a_field_of_the_config_and_every_field_but_given_is_an_option
      assert_equal(fields.sort, (Orchestrator::Configure::Config.members - [:given]).sort)
    end

    def test_every_option_has_a_flag_and_every_flag_an_option
      flags = Orchestrator::CLI::Usage::Flags::VERIFY.map(&:option)

      assert_equal(names.sort, flags.sort)
    end

    def test_every_option_has_a_type_and_every_type_an_option
      assert_equal(names.sort, Orchestrator::Configure::Types::KINDS.keys.sort)
    end

    def test_every_default_is_of_a_field_and_every_field_has_one_but_those_computed_at_the_run
      assert_equal(fields.sort - COMPUTED_DEFAULTS, Orchestrator::Configure::Config::DEFAULTS.keys.sort)
    end

    def test_every_field_that_a_test_runner_reads_is_a_field_of_an_option
      keyworded = Orchestrator::Configure::Config::RUNNER_KEYWORDS.values.flat_map(&:values)

      assert_empty(keyworded - fields)
    end

    def test_the_table_of_options_in_the_documentation_names_each_option_once
      rows = File.read(DOCUMENT, encoding: Encoding::UTF_8).scan(/^\| \[`([^`]+)`\]\(#[^)]+\) \|/).flatten
      kdl = Orchestrator::Configure::Origin.kdl(nil)
      spelled = names.map { |name| kdl.spell(name) }

      assert_equal(spelled.sort!, rows.sort!)
    end
  end
end
