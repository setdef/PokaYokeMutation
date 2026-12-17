# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify --ignore-static` as a user runs it, on the sample project,
# whose greeting is the one red rabbit in code that only the loading of its file
# runs, beside a whole verification of the same project.
class EndToEndIgnoreStaticTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  GREETING = "lib/shop/greeting.rb"
  private_constant(:GREETING)

  def ignoring
    shared_run("sample_project", "--ignore-static", "--reporters", "json", "--andon", "50")
  end

  def whole
    shared_run("sample_project", "--reporters", "json")
  end

  def statuses(outcome)
    outcome.report["files"].to_h { |file, entry| [file, entry["mutants"].map { |red_rabbit| red_rabbit["status"] }] }
  end

  def test_the_static_red_rabbit_is_ignored_and_no_other_red_rabbit_has_another_status
    ignored = statuses(ignoring)
    wholly = statuses(whole)

    assert_equal(
      [["Killed"], ["Ignored"], wholly.except(GREETING)],
      [wholly[GREETING], ignored[GREETING], ignored.except(GREETING)]
    )
  end

  def test_the_ignored_red_rabbit_is_still_reported_as_static
    mutants = ignoring.report["files"][GREETING]["mutants"]

    assert_equal([true], mutants.map { |red_rabbit| red_rabbit["static"] })
  end

  def test_the_ignored_red_rabbit_says_why_and_the_run_passes
    outcome = ignoring
    reasons = outcome.report["files"][GREETING]["mutants"].map { |red_rabbit| red_rabbit["statusReason"] }

    assert_equal([0, true], [outcome.status, reasons.all? { |reason| reason.include?("ignore-static is on") }])
  end
end
