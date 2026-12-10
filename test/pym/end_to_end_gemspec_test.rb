# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on a gem laid out as `bundle gem`
# lays it out: its Gemfile holds `gemspec`, and its gemspec requires its
# version file, which the default patterns match. Bundler loads that file
# while it sets up the bundle, before the loader's hook exists, so none of its
# red rabbits can take effect. The verification goes on: those red rabbits are
# Ignored, and the rest run through the poka-yokes.
class EndToEndGemspecTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  VERSION_FILE = "lib/invoice/version.rb"
  REASON = "Ruby loaded this file before pym could build its red rabbits into it, as when Bundler loads it while " \
    "it sets up the project's bundle, so pym can't run this red rabbit through your poka-yokes."
  private_constant(:REASON, :VERSION_FILE)

  # The fixture has no lockfile, and the gate's BUNDLE_FROZEN=true would stop
  # it before Bundler loaded the gemspec.
  def gemspec_project
    pins = LockedGems.specs(%w[minitest]).map { |spec| "gem #{spec.name.dump}, \"= #{spec.version}\"" }
    ["gemspec_project", { Gemfile: ["source \"https://rubygems.org\"", "", "gemspec", *pins, ""].join("\n") }]
  end

  def run_gem(**)
    run_in_copy(gemspec_project, env: { BUNDLE_FROZEN: "false", BUNDLE_PATH: gems_folder }, **)
  end

  def test_the_red_rabbits_of_a_file_that_bundler_loads_for_the_gemspec_are_ignored_and_the_run_goes_on
    assert_ignored_and_run(run_gem)
  end

  def test_the_same_where_ruby_has_no_fork
    assert_ignored_and_run(run_gem(requires: [WITHOUT_FORK]))
  end

  def values_of(outcome, file, field)
    values = outcome.report["files"][file]["mutants"].map { |red_rabbit| red_rabbit[field] }
    values.uniq
  end

  def assert_ignored_and_run(outcome)
    assert_equal(0, outcome.status, outcome.err)
    refute_bug_report(outcome.err)
    ignored = %w[status statusReason].map { |field| values_of(outcome, VERSION_FILE, field) }

    assert_equal([%w[Ignored], [REASON]], ignored)
    assert_equal(%w[Killed Survived], values_of(outcome, "lib/invoice.rb", "status").sort)
  end
end
