# frozen_string_literal: true

require_relative("../../../support/short_folder_name")
require_relative("../../../test_helper")
require "fileutils"
require "open3"
require "tmpdir"

module PokaYokeMutation
  # Checks where the settings of a command take the project's root from.
  class CLISettingsTest < Minitest::Test
    LIB = File.expand_path("../../../../lib", __dir__)
    PROGRAM = [
      "-I",
      LIB,
      "-r",
      "pym/namespace",
      "-r",
      "pym/orchestrator/cli/settings",
      "-e",
      "puts(PokaYokeMutation.module_eval('Orchestrator::CLI::Settings').new.root)",
    ].freeze
    private_constant(:LIB, :PROGRAM)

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

      assert_equal(File.realpath(project), root_from(ShortFolderName.of(project)))
    end

    # What a process that starts in +folder+ takes for the project's root.
    private def root_from(folder)
      out, err, status = Open3.capture3(RbConfig.ruby, *PROGRAM, chdir: folder)
      raise(err) unless status.success?

      out.chomp
    end
  end
end
