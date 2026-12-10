# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on projects whose bundle can't be set
# up. The project's Gemfile is at fault, not **Poka-Yoke Mutation**, so the
# run stops with status 2, says what Bundler raised and what to do, and writes
# no bug report.
class EndToEndBundleFailuresTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  MISSING_GEM = <<~GEMFILE
    source "https://rubygems.org"

    gem "no_such_gem_in_this_bundle"
  GEMFILE

  # The comma ends the line, so Ruby reads the next line as the gem's options,
  # and the file ends first.
  UNPARSABLE = <<~GEMFILE
    source "https://rubygems.org"

    gem "rake",
  GEMFILE

  # The fixture has no lockfile, and the gate's BUNDLE_FROZEN=true would stop
  # it before Bundler looked for the gem.
  UNFROZEN = { BUNDLE_FROZEN: "false" }.freeze
  FAILED = "pym can't set up the project's bundle, so it can't load the poka-yokes or run red rabbits through them."
  private_constant(:MISSING_GEM, :UNPARSABLE, :UNFROZEN, :FAILED)

  def test_a_gemfile_whose_gem_isnt_installed_stops_the_run_with_what_bundler_raised
    outcome = run_in_copy(["sample_project", { Gemfile: MISSING_GEM }], env: UNFROZEN)

    assert_stopped(outcome, "Bundler::GemNotFound: Could not find gem 'no_such_gem_in_this_bundle'")
  end

  def test_the_same_where_ruby_has_no_fork
    outcome = run_in_copy(["sample_project", { Gemfile: MISSING_GEM }], env: UNFROZEN, requires: [WITHOUT_FORK])

    assert_stopped(outcome, "Bundler::GemNotFound: Could not find gem 'no_such_gem_in_this_bundle'")
  end

  def test_a_gemfile_that_doesnt_parse_stops_the_run_with_what_bundler_raised
    outcome = run_in_copy(["sample_project", { Gemfile: UNPARSABLE }], env: UNFROZEN)

    assert_stopped(outcome, "Bundler::Dsl::DSLError", "There was an error parsing `Gemfile`", "unexpected end-of-input")
  end

  def assert_stopped(outcome, *parts)
    assert_equal([2, ""], [outcome.status, outcome.out])
    [FAILED, "bundle install", *parts].each { |part| assert_includes(outcome.err, part) }
    refute_bug_report(outcome.err)
  end
end
