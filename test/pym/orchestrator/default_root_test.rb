# frozen_string_literal: true

require_relative("../../test_helper")
require "fileutils"
require "minitest/mock"
require "pym/orchestrator/configure"
require "pym/orchestrator/isolation/fork_per_run"
require "pym/orchestrator/isolation/fresh_processes"
require "tmpdir"

module PokaYokeMutation
  # Checks that each default root in the orchestrator is the working folder
  # under the name that Dir.glob lists it by, as the root that the command
  # line takes is. On Windows the working folder can keep an 8.3 short name
  # that differs from the name of every file that pym lists inside it, which
  # refuses a pattern inside the root, and which a project's process, started
  # in the root, reads as its own working folder. A stand-in for the folder's
  # name gives another spelling on every system.
  #
  # This class runs serially because its tests replace `ListedFolder.of`, which every thread shares.
  class DefaultRootTest < Minitest::Test
    ListedFolder = SharedKernel::Generic::ProjectPaths::ListedFolder
    private_constant(:ListedFolder)

    def setup
      @folder = Dir.mktmpdir("pym-default-root-")
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def test_configure_takes_the_listed_working_folder_as_its_root
      options = { scope: [File.join(@folder, "lib", "*.rb")], testRunner: "rspec" }

      config = ListedFolder.stub(:of, @folder) { Orchestrator::Configure.call(options:) }

      assert_equal(options[:scope], config.scope)
    end

    def test_a_configure_that_was_built_takes_the_listed_working_folder_as_its_root
      options = { scope: [File.join(@folder, "lib", "*.rb")], testRunner: "rspec" }

      config = ListedFolder.stub(:of, @folder) { Orchestrator::Configure.new.call(options:) }

      assert_equal(options[:scope], config.scope)
    end

    def test_the_fresh_adapter_starts_its_processes_in_the_listed_working_folder
      built = launches(Orchestrator::Isolation::FreshLaunch) { Orchestrator::Isolation::FreshProcesses.new("/cache") }

      assert_equal([["/cache", "/listed"]], built)
    end

    def test_the_forking_adapter_starts_its_parent_in_the_listed_working_folder
      built = launches(Orchestrator::Isolation::ParentLaunch) do
        Orchestrator::Isolation::ForkPerRun.new("/cache", advice: Object.new)
      end

      assert_equal([["/cache", "/listed"]], built)
    end

    # What +launch+ was built with while the block ran, with the working folder
    # listed as /listed.
    private def launches(launch, &)
      built = []
      ListedFolder.stub(:of, "/listed") do
        launch.stub(:new, -> (*arguments) { built << arguments }, &)
      end
      built
    end
  end
end
