# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/config"

module PokaYokeMutation
  # Checks that a config holds the options that the stages use, with
  # StrykerJS's defaults, compares by value, and pairs each option's name with a
  # field.
  class ConfigTest < Minitest::Test
    Configure = Orchestrator::Configure
    private_constant(:Configure)

    parallelize_me!

    GIVEN = {
      scope: ["app/**/*.rb"],
      test_runner: "rspec",
      reporters: ["html"],
      concurrency: 2,
      zone_yellow: 10,
      zone_red: 30,
      andon: 50,
      timeout_ms: 1000,
      timeout_factor: 2.0,
      green_rabbit_test_timeout_minutes: 10,
      permit: ["StringLiteral"],
      allow_empty: true,
      incremental: true,
      force: true,
      minitest_test_files: ["test/**/*_test.rb"],
      rspec_test_files: ["spec/**/*_spec.rb"],
      log_level: "warn",
    }.freeze
    DEFAULTS = {
      reporters: %w[clear-text progress html],
      zone_yellow: 20,
      zone_red: 40,
      andon: nil,
      timeout_ms: 5000,
      timeout_factor: 1.5,
      green_rabbit_test_timeout_minutes: 5,
      permit: [],
      allow_empty: false,
      incremental: false,
      force: false,
      minitest_test_files: nil,
      rspec_test_files: nil,
      log_level: "info",
    }.freeze
    private_constant(:GIVEN, :DEFAULTS)

    def config(**)
      Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", **)
    end

    def test_holds_the_options_it_is_given
      assert_equal(GIVEN, Configure::Config.new(**GIVEN).to_h.slice(*GIVEN.keys))
    end

    def test_the_options_it_is_not_given_have_strykerjss_defaults
      assert_equal(DEFAULTS, Configure::Config::DEFAULTS.slice(*DEFAULTS.keys))
    end

    def test_a_config_takes_the_defaults_of_this_machine
      assert_equal(DEFAULTS, config.to_h.slice(*DEFAULTS.keys))
    end

    def test_a_config_built_with_no_word_about_it_has_every_option_at_its_default
      assert_equal([[], [:reporters]], [config.given, config(given: [:reporters]).given])
    end

    def test_a_config_takes_the_options_it_is_given_over_the_defaults
      assert_equal(3, config(concurrency: 3).concurrency)
    end

    def test_the_default_concurrency_of_this_machine_is_the_number_of_its_processors_less_one_above_four
      assert_equal(Configure::Config.default_concurrency(Etc.nprocessors), config.concurrency)
    end

    def test_one_to_four_processors_give_that_many_processes
      assert_equal([1, 2, 3, 4], (1..4).map { |processors| Configure::Config.default_concurrency(processors) })
    end

    def test_more_than_four_processors_give_one_process_fewer
      assert_equal([4, 7, 15], [5, 8, 16].map { |processors| Configure::Config.default_concurrency(processors) })
    end

    def test_configs_with_equal_members_are_equal
      assert_equal(config(concurrency: 2), config(concurrency: 2))
    end

    def test_configs_with_different_members_differ
      refute_equal(config(concurrency: 2), config(concurrency: 3))
    end

    def test_a_config_without_scope_is_refused
      assert_raises(ArgumentError) { Configure::Config.new(test_runner: "minitest") }
    end

    def test_a_config_without_a_test_runner_is_refused
      assert_raises(ArgumentError) { Configure::Config.new(scope: ["lib/**/*.rb"]) }
    end

    def test_a_keyword_that_is_no_field_is_refused
      assert_raises(ArgumentError) { config(timeoutMS: 1000) }
    end

    def test_the_option_names_are_strykerjss_but_open_report_which_is_stryker4ss_and_the_lean_names
      names = %w[scope testRunner reporters concurrency maxTestRunnerReuse zone.yellow zone.red andon]
      names.push("timeoutMS", "timeoutFactor", "greenRabbitTestTimeoutMinutes", "greenRabbitTestOnly", "ignoreStatic")
      names.push("permit", "allowEmpty", "incremental", "force", "openReport")
      names.push("minitest.testFiles", "rspec.testFiles", "logLevel")

      assert_equal(names, Configure::Config::OPTIONS.keys.grep_v(/\Adashboard\./))
    end

    def test_the_options_pair_with_every_field_once
      assert_equal(Configure::Config.members.sort - [:given], Configure::Config::OPTIONS.values.sort)
    end

    def test_the_arrays_of_the_defaults_are_frozen
      defaults = Configure::Config::DEFAULTS.values_at(:reporters, :permit)

      assert_equal([true, true], defaults.map(&:frozen?))
    end

    def test_the_default_of_permit_is_the_frozen_empty_list_that_the_config_names
      assert_same(Configure::Config::NO_PERMITS, Configure::Config::DEFAULTS[:permit])
      assert_empty(Configure::Config::NO_PERMITS)
      assert_predicate(Configure::Config::NO_PERMITS, :frozen?)
    end
  end
end
