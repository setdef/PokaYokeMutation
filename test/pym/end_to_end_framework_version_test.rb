# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, in projects whose bundle locks a
# Minitest or an rspec-core that the test runner doesn't take. The project's
# Gemfile is at fault, not **Poka-Yoke Mutation**, so the run stops with
# status 2, says which release the bundle loaded and which the test runner
# takes, and writes no bug report. The two gems are stand-ins of a few lines
# that say their versions, as a path gem of the project, so no install reaches
# the network.
class EndToEndFrameworkVersionTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  # The parts of Minitest 5.27.0 that the project's tests touch while they
  # load, and none of Minitest 6's `Runnable.run_suite`.
  OLD_MINITEST = {
    "gems/minitest/minitest.gemspec": <<~RUBY,
      Gem::Specification.new do |gem|
        gem.name = "minitest"
        gem.version = "5.27.0"
        gem.summary = "A Minitest that says its version."
        gem.authors = ["setdef"]
        gem.files = ["lib/minitest.rb", "lib/minitest/autorun.rb"]
      end
    RUBY
    "gems/minitest/lib/minitest.rb": <<~RUBY,
      module Minitest
        VERSION = "5.27.0"

        class Runnable
          def self.runnables = (@runnables ||= [])
          def self.inherited(subclass) = (super; Runnable.runnables << subclass)
        end

        class Test < Runnable
          def self.runnable_methods = public_instance_methods.grep(/\\Atest_/).map(&:to_s)
        end
      end
    RUBY
    "gems/minitest/lib/minitest/autorun.rb": "require \"minitest\"\n",
  }.freeze

  # The version of rspec-core 3.12.0, the one part of it that the adapter
  # reads first.
  OLD_RSPEC_CORE = {
    "gems/rspec-core/rspec-core.gemspec": <<~RUBY,
      Gem::Specification.new do |gem|
        gem.name = "rspec-core"
        gem.version = "3.12.0"
        gem.summary = "An rspec-core that says its version."
        gem.authors = ["setdef"]
        gem.files = ["lib/rspec/core.rb"]
      end
    RUBY
    "gems/rspec-core/lib/rspec/core.rb": <<~RUBY,
      module RSpec
        module Core
          module Version
            STRING = "3.12.0"
          end
        end
      end
    RUBY
  }.freeze
  private_constant(:OLD_MINITEST, :OLD_RSPEC_CORE)

  def test_a_bundle_that_locks_minitest_5_stops_the_run_naming_both_versions
    run_in_bundle(["bundled_project", OLD_MINITEST], from_copy: { :minitest => "gems/minitest" }) do |outcome, _|
      assert_stopped(outcome, "Minitest 5.27.0", "takes Minitest 6")
    end
  end

  def test_a_bundle_that_locks_rspec_core_below_3_13_stops_the_run_naming_both_versions
    run_in_bundle(
      %w[sample_project sample_rspec_project].push(OLD_RSPEC_CORE),
      from_copy: { :"rspec-core" => "gems/rspec-core" }
    ) do |outcome, _|
      assert_stopped(outcome, "rspec-core 3.12.0", "takes rspec-core 3.13")
    end
  end

  def assert_stopped(outcome, found, taken)
    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, found)
    assert_includes(outcome.err, taken)
    assert_includes(outcome.err, "can't run red rabbits through them")
    refute_bug_report(outcome.err, "NoMethodError")
  end
end
