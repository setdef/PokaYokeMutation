# frozen_string_literal: true

require_relative("../support/local_bundle")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "tmpdir"

# Installs the bundle of a project whose Gemfile names `pym` and locks a
# Prism below 1.7, into a BUNDLE_PATH with the lockfile frozen, and runs
# `pym verify` there as the app runs the orchestrator. The bundle resolves,
# because the gem depends on no other gem, and installing it builds nothing.
# The project's poka-yokes load the Prism and the Minitest that the project
# locks, while `pym` parses with a Prism of its own, outside the bundle.
class EndToEndLocalBundleTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  def test_a_bundle_that_locks_an_older_prism_runs_and_builds_nothing
    in_copy(%w[bundled_project locked_prism_project]) do |root|
      bundle = LocalBundle.new(root, File.join(root, "gems"))
      bundle.install
      status, out, err = bundle.verify("--log-level", "warn")
      expected = [0, "", ["1.6.0", Gem.loaded_specs["minitest"].version.to_s], []]

      assert_equal(expected, [status, err, seen_in(root), bundle.built], out)
    end
  end

  private def seen_in(root)
    File.read(File.join(root, "gems-seen")).lines(chomp: true)
  end
end
