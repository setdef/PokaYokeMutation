# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/error"
require "pym/orchestrator/mutation_server/configuration"
require "tmpdir"

module PokaYokeMutation
  # Checks which configuration file `configure` takes, and what it answers.
  class MutationServerConfigurationTest < Minitest::Test
    Configure = Orchestrator::Configure
    MutationServer = Orchestrator::MutationServer
    private_constant(:Configure, :MutationServer)

    parallelize_me!

    def in_project
      Dir.mktmpdir do |outer|
        root = File.join(outer, "shop")
        FileUtils.mkdir_p(File.join(root, "test"))
        FileUtils.mkdir_p(File.join(root, ".config/pym"))
        File.write(File.join(root, ".config/pym/config.kdl"), "concurrency 3\n")
        File.write(File.join(outer, "other.kdl"), "concurrency 4\n")
        yield(MutationServer::Configuration.new(File.realpath(root), { timeoutMS: 9 }.transform_keys(&:to_s)))
      end
    end

    def fault(configuration, params)
      configuration.call(params)

      flunk("No fault for #{params}")
    rescue MutationServer::Fault => e
      [e.code, e.message]
    end

    def test_it_answers_with_the_version_of_the_protocol_that_the_vscode_plugin_requires
      in_project { |configuration| assert_equal({ version: "0.4.0" }, configuration.call({})) }
    end

    def test_with_no_file_each_request_reads_the_file_that_a_run_finds_and_the_options_after_the_words
      config = in_project do |configuration|
        configuration.call({})
        configuration.read
      end

      assert_equal([3, 9], [config.concurrency, config.timeout_ms])
    end

    def test_a_file_named_from_the_root_is_read_for_every_later_request
      in_project do |configuration|
        File.write(File.join(configuration.root, "serve.kdl"), "concurrency 2\n")
        configuration.call({ configFilePath: "serve.kdl" })

        assert_equal(2, configuration.read.concurrency)
      end
    end

    def test_a_file_outside_the_root_is_refused_and_the_file_before_it_stays
      in_project do |configuration|
        refused = fault(configuration, { configFilePath: "../other.kdl" })

        assert_equal(
          [
            [-32_602, %(The configuration file "../other.kdl" is outside the project's root. Name a file inside it.)],
            3,
          ],
          [refused, configuration.read.concurrency]
        )
      end
    end

    def test_a_file_that_a_whole_path_names_outside_the_root_is_refused
      in_project do |configuration|
        whole = File.join(File.dirname(configuration.root), "other.kdl")

        assert_equal(-32_602, fault(configuration, { configFilePath: whole }).first)
      end
    end

    def test_a_file_outside_the_root_that_does_not_exist_is_refused_as_one_that_does
      in_project do |configuration|
        assert_equal(-32_602, fault(configuration, { configFilePath: "../missing.kdl" }).first)
      end
    end

    def test_a_link_inside_the_root_to_a_file_outside_it_is_refused
      in_project do |configuration|
        other = File.join(File.dirname(configuration.root), "other.kdl")
        File.symlink(other, File.join(configuration.root, "link.kdl"))

        assert_equal(-32_602, fault(configuration, { configFilePath: "link.kdl" }).first)
      end
    end

    def test_a_path_in_the_users_folder_is_refused
      in_project do |configuration|
        assert_equal(-32_602, fault(configuration, { configFilePath: "~/pym-no-such-config.kdl" }).first)
      end
    end

    def test_a_path_that_names_a_user_the_system_lacks_is_refused
      in_project do |configuration|
        assert_equal(-32_602, fault(configuration, { configFilePath: "~no-such-user-of-pym/x.kdl" }).first)
      end
    end

    def test_a_path_that_isnt_text_is_invalid_params
      in_project do |configuration|
        assert_equal(
          [-32_602, 'The "configFilePath" of the request is a string.'],
          fault(configuration, { configFilePath: 1 })
        )
      end
    end

    def test_a_file_that_the_run_would_refuse_raises_its_error
      in_project do |configuration|
        error = assert_raises(Configure::Error) { configuration.call({ configFilePath: "missing.kdl" }) }

        assert_includes(error.message, "missing.kdl")
      end
    end
  end
end
