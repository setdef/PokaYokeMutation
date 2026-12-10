# frozen_string_literal: true

require_relative("../../../support/settings_root")
require_relative("../../../support/short_folder_name")
require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/configure"
require "pym/orchestrator/scope/files"
require "tmpdir"

module PokaYokeMutation
  # Checks where the settings of a command take the project's root from.
  class CLISettingsTest < Minitest::Test
    parallelize_me!

    def setup
      @folder = Dir.mktmpdir("pym-cli-settings-")
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def test_the_root_is_the_working_folder_under_the_name_that_a_glob_lists
      project = File.join(@folder, "a project with a long name")
      FileUtils.mkdir_p(project)

      assert_equal(File.realpath(project), SettingsRoot.from(ShortFolderName.of(project)))
    end

    def test_an_absolute_scope_pattern_inside_a_root_taken_in_a_short_named_folder_is_inside_it
      project = File.join(@folder, "a project with a long name")
      FileUtils.mkdir_p(File.join(project, "lib"))
      File.write(File.join(project, "lib", "shop.rb"), "")
      root = SettingsRoot.from(ShortFolderName.of(project))
      pattern = File.join(File.realpath(project), "lib", "*.rb")
      options = { scope: [pattern], testRunner: "rspec" }

      assert_equal([pattern], Orchestrator::Configure.call(root:, options:).scope)
      assert_equal(%w[lib/shop.rb], Orchestrator::Scope::Files.new(root, [pattern]).to_a)
    end
  end
end
