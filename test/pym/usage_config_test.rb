# frozen_string_literal: true

require_relative("../support/config_project")
require_relative("../support/usage_spec")
require "concurrent/delay"
require "pym/orchestrator/cli/choices"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/configure/origin"
require "pym/orchestrator/configure/types"
require "pym/orchestrator/log"
require "pym/project_process/test_runners"

module PokaYokeMutation
  # Holds the config block of pym.usage.kdl, from which the reference page of
  # the configuration file comes (tasks/usage_pages.rb), to the options that
  # pym takes: their names, the flags of pym verify that give them, the types
  # and number of their values, their defaults, and their choices. Each of
  # the block's examples is a configuration file that pym reads.
  class UsageConfigTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    SPEC = Concurrent::Delay.new { UsageSpec.read }
    KDL = Orchestrator::Configure::Origin.kdl("config.kdl")
    FILE = :".config/pym/config.kdl"
    # The minitest test runner, and not Configure, gives these when the option
    # has no value.
    RUNNER_DEFAULTS = { "minitest.test-files": ProjectProcess::TestRunners::MinitestRunner::FILES }.freeze
    CHOICES = {
      "test-runner": ProjectProcess::TestRunners::BY_NAME.keys,
      reporters: Orchestrator::CLI::Choices::REPORTER_NAMES,
      "log-level": Orchestrator::Log::LEVELS,
      "dashboard.report-type": %w[full mutationScore],
    }.freeze
    NO_VALUE = [nil, []].freeze
    private_constant(:SPEC, :KDL, :FILE, :RUNNER_DEFAULTS, :CHOICES, :NO_VALUE)

    def test_the_spec_has_each_option_that_pym_takes
      names = Orchestrator::Configure::Config::OPTIONS.keys.map { |name| KDL.spell(name).to_sym }

      assert_equal(names.sort!, options.keys.sort)
    end

    def test_each_option_has_the_flag_of_pym_verify_that_has_its_name
      verify = SPEC.value!.command(:verify)

      assert_equal(
        options.to_h { |name, _option| [name, verify.flag(name.to_s)&.names&.sort] },
        options.transform_values { |option| option.flags.sort }
      )
    end

    def test_each_option_takes_the_values_that_its_kind_takes
      kinds = options.to_h { |name, _option| [name, [kind(name).list?, kind(name).types.sort]] }

      assert_equal(kinds, options.transform_values { |option| [option.list?, option.types.sort] })
    end

    def test_each_default_is_the_value_that_pym_gives_an_option_that_no_file_gives
      declared = options.transform_values(&:default).reject { |_name, value| NO_VALUE.include?(value) }

      assert_equal(declared.to_h { |name, _value| [name, by_default(name)] }, declared)
    end

    def test_an_option_without_a_default_or_a_note_has_no_value_from_pym
      silent = options.select { |_name, option| NO_VALUE.include?(option.default) && !option.default_note }

      assert_equal(silent.keys, silent.keys.select { |name| NO_VALUE.include?(by_default(name)) })
    end

    def test_the_choices_of_an_option_are_those_that_pym_takes
      declared = options.transform_values(&:choices).reject { |_name, choices| choices.empty? }

      assert_equal(CHOICES, declared)
    end

    def test_each_option_has_a_long_help_and_an_example
      described = options.transform_values { |option| [!option.long_help.nil?, !option.examples.empty?] }

      assert_equal(options.transform_values { [true, true] }, described)
    end

    def test_each_example_is_a_configuration_file_that_gives_its_option
      given = options.to_h do |name, option|
        [name, option.examples.map { |example| configure({ FILE => "#{example}\n" }).given.include?(field(name)) }]
      end

      assert_equal(options.transform_values { |option| [true] * option.examples.size }, given)
    end

    private def options
      SPEC.value!.options.to_h { |option| [option.name.to_sym, option] }
    end

    private def by_default(name)
      @by_default ||= configure
      RUNNER_DEFAULTS.fetch(name) { @by_default.public_send(field(name)) }
    end

    private def field(name)
      Orchestrator::Configure::Config::OPTIONS[camel(name)]
    end

    private def kind(name)
      Orchestrator::Configure::Types::KINDS[camel(name)]
    end

    private def camel(name)
      Orchestrator::Configure::Config::OPTIONS.keys.find { |option| KDL.spell(option) == name.to_s }
    end
  end
end
