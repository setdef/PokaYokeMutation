# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/configure/sources"
require_relative("../../../support/config_files")

module PokaYokeMutation
  # Checks how Configure finds the configuration file that the user names: the
  # file read, and the errors for a file in another format and a file that
  # can't be used.
  class ConfigureSourcesNamedTest < Minitest::Test
    parallelize_me!

    include ConfigFiles

    HOW_TO_WRITE = "Write the options in KDL, one line for each option, named as its flag is without the --, " \
      "as in test-runner rspec"
    private_constant(:HOW_TO_WRITE)

    def test_a_named_kdl_file_is_read_even_when_the_default_file_and_leftovers_exist
      in_project(".config/pym/config.kdl": "", "stryker.config.json": "{}", "other.kdl": "") do |root|
        located = Orchestrator::Configure::Sources.locate(root, "other.kdl")

        assert_equal(["other.kdl", File.join(root, "other.kdl")], [located.label, located.source.path])
        assert_instance_of(Orchestrator::Configure::Sources::KdlFile, located.source)
      end
    end

    def test_a_named_file_ends_in_kdl_whatever_the_case
      in_project("a.KDL": "", "b.Kdl": "") do |root|
        assert_equal(
          %w[a.KDL b.Kdl],
          %w[a.KDL b.Kdl].map { |name| Orchestrator::Configure::Sources.locate(root, name).label }
        )
      end
    end

    def test_a_named_file_may_have_an_absolute_path
      in_project("elsewhere.kdl": "") do |root|
        path = File.join(root, "elsewhere.kdl")

        assert_equal(path, Orchestrator::Configure::Sources.locate(File.join(root, "nowhere"), path).source.path)
      end
    end

    def test_a_named_file_that_does_not_exist_is_an_error
      in_project(".config/pym/config.kdl": "") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, "missing.kdl") }
        assert_equal("The configuration file missing.kdl doesn't exist.", error.message)
      end
    end

    def test_a_named_file_that_starts_with_a_user_who_does_not_exist_is_an_error_that_says_so
      in_project do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, "~nosuchuser/pym.kdl") }
        assert_equal(
          ["The configuration file ~nosuchuser/pym.kdl can't be found: #{error.cause.message}.", ArgumentError],
          [error.message, error.cause.class]
        )
      end
    end

    def test_a_named_folder_is_an_error
      in_project("conf.kdl/": nil) do |root|
        assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, "conf.kdl") }
      end
    end

    def test_a_named_json_or_yaml_file_is_an_error_that_says_how_to_write_the_kdl_file
      in_project("a.json": "{}", "b.yml": "{}", "c.YAML": "{}") do |root|
        messages = %w[a.json b.yml c.YAML].map { |name| refusal(root, name) }

        assert_equal(
          %w[a.json b.yml c.YAML].map do |name|
            "pym reads configuration only from KDL files, so it doesn't read #{name}. #{HOW_TO_WRITE}, " \
              "in a file whose name ends in .kdl, and name that file with --config-file."
          end,
          messages
        )
      end
    end

    def test_a_named_file_in_another_format_is_an_error
      in_project("pym.toml": "") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, "pym.toml") }
        assert_equal("pym.toml isn't a KDL file. Name a file whose name ends in .kdl.", error.message)
      end
    end

    def test_a_named_file_with_no_extension_is_an_error
      in_project(pym: "") do |root|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, "pym") }
        assert_equal("pym isn't a KDL file. Name a file whose name ends in .kdl.", error.message)
      end
    end

    private def refusal(root, name)
      error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources.locate(root, name) }
      error.message
    end
  end
end
