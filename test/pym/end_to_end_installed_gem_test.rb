# frozen_string_literal: true

require_relative("../support/gem_home")
require_relative("../support/locked_gems")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "tmpdir"

# Runs `pym verify` outside any bundle, as the app runs the orchestrator, in
# a project that has a Gemfile and whose gems `gem install` put in a folder.
# The project's poka-yokes load the gem versions that its Gemfile locks,
# though RubyGems alone would load newer ones.
class EndToEndInstalledGemTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  PROJECT = %w[bundled_project locked_gem_project].freeze
  # The log level that leaves out the green rabbit test's line, so that standard error holds only what `pym`
  # writes that it shouldn't.
  QUIET = %w[--log-level warn].freeze
  private_constant(:PROJECT, :QUIET)

  def seen(outcome, root)
    [outcome.status, outcome.err, File.read(File.join(root, "fixture-seen"))]
  end

  def test_a_run_outside_the_projects_bundle_runs_the_projects_poka_yokes_inside_it
    run_outside_bundle(PROJECT, *QUIET) { |*run| assert_equal([0, "", "1.0.0"], seen(*run)) }
  end

  def test_a_relative_bundle_gemfile_names_the_gemfile_in_the_projects_root
    run_outside_bundle(PROJECT, *QUIET, env: { BUNDLE_GEMFILE: "Gemfile" }) do |*run|
      assert_equal([0, "", "1.0.0"], seen(*run))
    end
  end

  def test_a_gems_rb_is_the_projects_gemfile
    run_outside_bundle(PROJECT, *QUIET, gemfile: "gems.rb") { |*run| assert_equal([0, "", "1.0.0"], seen(*run)) }
  end
end
