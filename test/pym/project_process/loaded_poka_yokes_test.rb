# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/bundle_setup_error"
require "pym/project_process/loaded_poka_yokes"
require "pym/project_process/run_report"
require "pym/project_process/unbundled_runner"
require "stringio"

module PokaYokeMutation
  # What a project process says when its tests can't load, and why.
  class LoadedPokaYokesTest < Minitest::Test
    include ProjectSideStandIns

    parallelize_me!

    def lines(io)
      io.string.lines.map { |line| JSON.parse(line, symbolize_names: true) }
    end

    def test_a_bundle_that_cant_be_set_up_is_said_on_its_own_line_and_raised_again
      raised = ProjectProcess::BundleSetupError.new("Bundler::GemNotFound: Could not find gem 'shop'")
      io = StringIO.new
      runner = ProjectProcess::UnbundledRunner.new(raised)

      error = assert_raises(ProjectProcess::BundleSetupError) do
        ProjectProcess::LoadedPokaYokes.of(runner, ProjectProcess::RunReport.new(io))
      end

      assert_same(raised, error)
      assert_equal([{ bundle_error: "Bundler::GemNotFound: Could not find gem 'shop'" }], lines(io))
    end

    def test_the_stand_in_for_a_runner_runs_no_poka_yoke_either
      raised = ProjectProcess::BundleSetupError.new("Bundler::GemNotFound: Could not find gem 'shop'")
      runner = ProjectProcess::UnbundledRunner.new(raised)

      error = assert_raises(ProjectProcess::BundleSetupError) { runner.run(%w[a], bail: false, observer: nil) }

      assert_same(raised, error)
    end

    def test_the_stand_in_for_a_runner_loaded_no_file_either
      raised = ProjectProcess::BundleSetupError.new("Bundler::GemNotFound: Could not find gem 'shop'")
      runner = ProjectProcess::UnbundledRunner.new(raised)

      assert_same(raised, assert_raises(ProjectProcess::BundleSetupError) { runner.loaded_files })
    end

    def test_poka_yokes_that_raise_while_they_load_are_still_said_as_load_errors
      io = StringIO.new
      runner = Runner.new("passed", NameError.new("uninitialized constant Shop"))

      assert_raises(NameError) { ProjectProcess::LoadedPokaYokes.of(runner, ProjectProcess::RunReport.new(io)) }
      assert_equal([{ load_error: "NameError: uninitialized constant Shop" }], lines(io))
    end
  end
end
