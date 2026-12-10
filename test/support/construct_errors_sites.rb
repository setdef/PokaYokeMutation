# frozen_string_literal: true

require_relative("../test_helper")
require_relative("silent_policy")
require_relative("site_case")
require "pym/orchestrator/language_constructs/error_simulator/walk"

module PokaYokeMutation
  # Runs the real red rabbits of a language construct's errors through the instrumenter: the
  # instrumented file with no red rabbit active must print what the original prints, and with
  # each red rabbit active, what its plain red rabbit prints. The test class includes
  # SiteCase too, for the programs it runs.
  module ::ConstructErrorsSites
    ErrorSimulator = Orchestrator::LanguageConstructs::ErrorSimulator
    private_constant(:ErrorSimulator)

    # Checks +source+ with every red rabbit that the error simulator makes of it with
    # +construct_errors+, and returns the red rabbits. The switch of each must wrap a node of
    # the class +holder+, or, with an array of classes, of the class at the place of the red
    # rabbit's change, in the order of the red rabbits. The program must print something
    # different for each red rabbit, so that a red rabbit that changes nothing can't pass.
    # With +warnings+ false,
    # what the programs write to standard error doesn't count, for a site where
    # Ruby warns once for each branch of the switch.
    def assert_errors_site(source, construct_errors, holder:, warnings: true)
      parsed = ErrorSimulator::ParsedFile.of("case.rb", Prism.parse(source))
      simulated_errors = [construct_errors]
      red_rabbits = ErrorSimulator::Walk.new(parsed, simulated_errors:, policy: SilentPolicy.of).red_rabbits
      holders = holder.is_a?(Array) ? holder : [holder] * red_rabbits.size

      assert_instrumented(source, instrumented(source, red_rabbits), red_rabbits.zip(holders), warnings:)
      red_rabbits
    end

    def assert_instrumented(source, result, red_rabbits_and_holders, warnings: true)
      assert_empty(result.skipped)
      assert_equal(source.count("\n"), result.source.count("\n"), "The instrumented source has other lines.")
      red_rabbits_and_holders.each { |red_rabbit, holder| assert_switch_wraps(holder, result.source, red_rabbit) }
      red_rabbits_and_holders.group_by(&:last).each do |holder, group|
        assert_runs_like_its_red_rabbits(source, result.source, group.map(&:first), holder:, warnings:)
      end
    end
  end
end
