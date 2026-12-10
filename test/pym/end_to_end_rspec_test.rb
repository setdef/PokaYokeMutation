# frozen_string_literal: true

require_relative("../report_schema")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, in a fresh process, on EndToEndTest's
# sample project with RSpec in place of Minitest: the sample in
# test/fixtures/sample_project, with the specs, the .rspec, and the
# configuration of test/fixtures/sample_rspec_project copied over it. The
# specs check what the sample's Minitest tests check, so the verification
# gives the same red rabbits the same statuses.
class EndToEndRSpecTest < Minitest::Test
  include ReportSchema
  include WholeRuns

  parallelize_me!

  PROJECT = %w[sample_project sample_rspec_project].freeze
  # Each red rabbit that the sample is built to give, by its file, line, language construct,
  # and replacement, with its status in the JSON log and whether it is static.
  BUILT = {
    ["lib/shop/price.rb", 9, "ArithmeticOperator", "price - tax"] => ["Killed", false],
    ["lib/shop/price.rb", 13, "EqualityOperator", "age > 65"] => ["Survived", false],
    ["lib/shop/refund.rb", 7, "ArithmeticOperator", "price / 2"] => ["NoCoverage", false],
    ["lib/shop/countdown.rb", 8, "AssignmentOperator", "count += 1"] => ["Timeout", false],
    ["lib/shop/greeting.rb", 6, "StringLiteral", '""'] => ["Killed", true],
  }.freeze
  # The controls that the clear-text log lists for the red rabbit falsely accepted.
  FALSELY_ACCEPTED_CONTROLS =
    "Controls:\n    Shop counts a pensioner as a senior\n    Shop counts no child as a senior\n"
  private_constant(:BUILT, :PROJECT, :FALSELY_ACCEPTED_CONTROLS)

  def test_a_run_of_the_specs_reports_each_status_the_sample_is_built_to_give
    assert_reported(run_in_copy(PROJECT, "--andon", "50"))
  end

  def assert_reported(outcome)
    report = outcome.report

    assert_valid_report(report)
    assert_equal([0, BUILT], [outcome.status, built_red_rabbits(report)])
    assert_includes(outcome.out, FALSELY_ACCEPTED_CONTROLS)
  end

  def built_red_rabbits(report)
    found = report["files"].flat_map do |file, entry|
      entry["mutants"].map do |red_rabbit|
        key = [file, red_rabbit.dig("location", "start", "line"), red_rabbit["mutatorName"], red_rabbit["replacement"]]
        [key, [red_rabbit["status"], red_rabbit["static"]]]
      end
    end
    found.to_h.slice(*BUILT.keys)
  end
end
