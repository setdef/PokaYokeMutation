# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/sources"
require_relative("../../../support/config_files")

module PokaYokeMutation
  # Checks how Configure finds the configuration file when none is named: the
  # KDL file, and the errors for a leftover JSON or YAML file.
  class ConfigureSourcesTest < Minitest::Test
    parallelize_me!

    include ConfigFiles

    HOW_TO_WRITE = "Write the options in KDL, one line for each option, named as its flag is without the --, " \
      "as in test-runner rspec"
    private_constant(:HOW_TO_WRITE)

    def test_finds_nothing_in_a_project_with_no_configuration_file
      in_project { |root| assert_nil(Orchestrator::Configure::Sources.locate(root)) }
    end

    def test_finds_the_kdl_file_in_the_config_folder
      in_project(".config/pym/config.kdl": "andon 50\n") do |root|
        located = Orchestrator::Configure::Sources.locate(root)

        assert_equal(
          [".config/pym/config.kdl", File.join(root, ".config/pym/config.kdl")],
          [located.label, located.source.path]
        )
        assert_instance_of(Orchestrator::Configure::Sources::KdlFile, located.source)
      end
    end

    def test_a_source_it_finds_labels_its_errors_with_the_file_name
      in_project(".config/pym/config.kdl": "andon {") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root).source.read }
        assert_match(%r{\A\.config/pym/config\.kdl isn't valid KDL}, error.message)
      end
    end

    def test_a_leftover_json_file_with_no_kdl_file_is_an_error_that_says_how_to_write_the_kdl_file
      in_project("stryker.config.json": "{}") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root) }
        assert_equal(
          "pym reads configuration only from KDL files, so it doesn't read stryker.config.json. " \
            "#{HOW_TO_WRITE}, in .config/pym/config.kdl.",
          error.message
        )
      end
    end

    def test_a_leftover_yaml_file_with_no_kdl_file_is_an_error_that_names_the_file
      in_project("stryker.config.yml": "{}") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root) }
        assert_includes(error.message, "so it doesn't read stryker.config.yml. ")
      end
    end

    def test_two_leftover_files_with_no_kdl_file_are_one_error_that_names_both
      in_project("stryker.config.json": "{}", "stryker.config.yml": "{}") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root) }
        assert_includes(error.message, "so it doesn't read stryker.config.json or stryker.config.yml. ")
      end
    end

    def test_leftover_files_beside_the_kdl_file_are_left_alone
      in_project(".config/pym/config.kdl": "", "stryker.config.json": "{}", "stryker.config.yml": "{}") do |root|
        assert_instance_of(Orchestrator::Configure::Sources::KdlFile, Orchestrator::Configure::Sources.locate(root).source)
      end
    end
  end
end
