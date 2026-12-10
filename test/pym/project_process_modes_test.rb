# frozen_string_literal: true

require_relative("../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../support/project_side_stand_ins")
require_relative("../support/runtime_process")
require "pym/project_process"
require "tmpdir"

module PokaYokeMutation
  # Which mode's code a project process loads: only the code of the mode that
  # it runs, because on Windows each file that Ruby requires costs a Ruby start
  # about half a millisecond, whatever the file holds.
  class ProjectProcessModesTest < Minitest::Test
    include ProjectSideStandIns
    include RuntimeProcess

    parallelize_me!

    # Requires the entry point, runs +lookup+, and prints the mode files that
    # have loaded.
    def loaded_modes(lookup)
      program = <<~RUBY
        require "pym/project_process"
        #{lookup}
        puts %w[ahead fork_parent fresh].select { |mode|
          $LOADED_FEATURES.any? { |path| path.end_with?("/pym/project_process/\#{mode}.rb") }
        }.join(" ")
      RUBY
      # The process starts in the root of a project with no Gemfile, so that it
      # sets up no bundle.
      Dir.mktmpdir("pym-project-") { |root| run_program(program, folder: root) }
    end

    # Requires the entry point, runs +lookup+, and gives what it prints.
    def loaded_modes_report(lookup)
      # No Gemfile, so that the process sets up no bundle.
      Dir.mktmpdir("pym-project-") do |root|
        run_program("require \"pym/project_process\"\n#{lookup}", folder: root)
      end
    end

    def test_the_entry_point_loads_no_mode
      assert_equal(["\n", []], loaded_modes(""))
    end

    def test_looking_up_a_mode_loads_that_mode_alone
      { ahead: "ahead", "fork-parent": "fork_parent", fresh: "fresh" }.each do |mode, file|
        lookup = "module PokaYokeMutation; ProjectProcess::MODES.fetch(#{mode.name.dump}).call; end"

        assert_equal(["#{file}\n", []], loaded_modes(lookup), mode)
      end
    end

    # The project's tests run in this process, so a name of the gem's that they
    # qualify, such as PokaYokeMutation::Orchestrator::Isolation, has to fail there as it does anywhere.
    def test_a_process_with_a_mode_loaded_has_no_public_constant_but_the_active_holder
      ProjectProcess::MODES.each_key do |mode|
        lookup = "module PokaYokeMutation; ProjectProcess::MODES.fetch(#{mode.dump}).call; p constants; end"

        assert_equal(["[:Active]\n", []], loaded_modes_report(lookup), mode)
      end
    end

    def test_each_name_gives_its_mode
      modes = ProjectProcess::MODES.transform_values(&:call)
      expected = {
        ahead: ProjectProcess::Ahead,
        "fork-parent": ProjectProcess::ForkParent,
        fresh: ProjectProcess::Fresh,
      }.transform_keys(&:to_s)

      assert_equal(expected, modes)
    end

    # The mode's code loads before the hook, as the rest of the gem's code in
    # the process does, so that none of it comes through the hook.
    def test_the_entry_point_loads_its_mode_before_it_installs_the_loader
      loader = Loader.new
      seen = []
      mode = lambda {
        seen << loader.installed
        Mode
      }
      modes = { fresh: mode }.transform_keys(&:to_s)
      ProjectProcess.main(%w[fresh /cache minitest {} 0.run 0.results], loader, modes)

      assert_equal([nil], seen)
    end
  end
end
