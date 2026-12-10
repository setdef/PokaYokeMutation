# frozen_string_literal: true

require_relative("../../support/config_project")
require_relative("../../test_helper")

module PokaYokeMutation
  # Checks that Configure merges the defaults, the configuration file, and the
  # options from the command line into one config, with the file over the
  # defaults and the command line over the file, and finds the file as
  # Orchestrator::Configure::Sources does.
  class ConfigureTest < Minitest::Test
    parallelize_me!

    include ConfigProject

    FILE = <<~KDL
      test-runner rspec
      reporters html
      concurrency 2
      zone {
        yellow 10
        red 30
      }
      andon 50
      timeout-ms 1000
      timeout-factor 2
      green-rabbit-test-timeout-minutes 10
      permit BooleanLiteral
      allow-empty #true
      log-level debug
      scope "lib/models/**/*.rb"
    KDL
    KDL_FILE = { ".config/pym/config.kdl": FILE }.freeze
    FROM_FILE = {
      scope: ["lib/models/**/*.rb"],
      test_runner: "rspec",
      reporters: ["html"],
      concurrency: 2,
      zone_yellow: 10,
      zone_red: 30,
      andon: 50,
      timeout_ms: 1000,
      timeout_factor: 2.0,
      green_rabbit_test_timeout_minutes: 10,
      permit: ["BooleanLiteral"],
      allow_empty: true,
      minitest_test_files: nil,
      rspec_test_files: nil,
      log_level: "debug",
    }.freeze
    private_constant(:FILE, :KDL_FILE, :FROM_FILE)

    def test_a_project_with_no_file_and_no_options_gets_the_defaults
      config = configure

      assert_equal(Orchestrator::Configure::Config.new(scope: config.scope, test_runner: "minitest"), config)
    end

    def test_reads_the_kdl_file
      assert_equal(FROM_FILE, configure(KDL_FILE).to_h.slice(*FROM_FILE.keys))
    end

    def test_an_option_the_file_leaves_out_keeps_its_default
      config = configure(kdl_config("andon 50\n"))

      assert_equal([20, 40, 50], [config.zone_yellow, config.zone_red, config.andon])
    end

    def test_a_file_with_no_options_gives_the_defaults
      assert_equal(configure, configure(kdl_config("")))
    end

    def test_a_null_andon_in_the_file_means_no_andon
      assert_nil(configure(kdl_config("andon #null\n")).andon)
    end

    def test_a_whole_number_timeout_factor_becomes_a_float
      assert_instance_of(Float, configure(KDL_FILE).timeout_factor)
    end

    def test_an_option_from_the_command_line_overrides_the_file
      config = configure(KDL_FILE, options: { :testRunner => "minitest", :andon => 75 })

      assert_equal(["minitest", 75, 10], [config.test_runner, config.andon, config.zone_yellow])
    end

    def test_the_command_line_replaces_a_list_instead_of_adding_to_it
      config = configure(KDL_FILE, options: { :scope => ["lib/a.rb"], :reporters => %w[json progress] })

      assert_equal([["lib/a.rb"], %w[json progress]], [config.scope, config.reporters])
    end

    def test_the_command_line_names_an_option_as_a_symbol_or_a_string
      assert_equal(7, configure(options: { timeoutMS: 7 }).timeout_ms)
    end

    def test_a_named_file_is_read_in_place_of_the_default_files
      config = configure(KDL_FILE.merge("other.kdl": "concurrency 3\n"), file: "other.kdl")

      assert_equal([3, "minitest"], [config.concurrency, config.test_runner])
    end

    def test_a_named_file_that_does_not_exist_is_an_error
      assert_equal("The configuration file nowhere.kdl doesn't exist.", refusal({}, file: "nowhere.kdl"))
    end

    def test_a_file_that_is_not_valid_names_itself_in_the_error
      assert_match(%r{\A\.config/pym/config\.kdl isn't valid KDL at line 1, }, refusal(kdl_config("andon {\n")))
    end
  end
end
