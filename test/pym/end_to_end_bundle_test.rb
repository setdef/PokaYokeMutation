# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify`, as the app runs the orchestrator, in a project that has
# `pym` in its Gemfile, in the environment of a user whose project's bundle
# is installed into a BUNDLE_PATH. Every process that `pym` starts for the
# project sets up the project's bundle.
class EndToEndBundleTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  def test_a_run_inside_the_projects_bundle_runs_the_projects_poka_yokes_inside_it
    run_in_bundle("bundled_project", "--log-level", "warn") do |outcome, root|
      gemfile = File.join(root, "Gemfile")
      # The BUNDLE_FROZEN of the environment that ran `pym` reached the
      # project's processes, as every BUNDLE_ variable of it does.
      expected = [0, "", %w[Killed Killed Killed], [File.realpath(gemfile), "bundled", "false"], true]

      assert_equal(
        expected,
        [outcome.status, outcome.err, statuses(outcome), seen_in(root), File.exist?("#{gemfile}.lock")]
      )
    end
  end

  private def statuses(outcome)
    outcome.report["files"]["lib/doubler.rb"]["mutants"].map { |red_rabbit| red_rabbit["status"] }
  end

  private def seen_in(root)
    gemfile, bundled, frozen = File.read(File.join(root, "bundle-seen")).lines(chomp: true)
    [File.realpath(gemfile), bundled, frozen.to_s]
  end
end
