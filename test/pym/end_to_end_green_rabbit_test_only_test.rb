# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify --green-rabbit-test-only` as a user runs it, on a project
# with a red rabbit that no poka-yoke reaches, beside a whole verification of the
# same project.
class EndToEndGreenRabbitTestOnlyTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  LINE = /^Miss rate at least \d+\.\d\d%: (\d+) red rabbits? ha(?:s|ve) no controls, and (\d+) haven't run through/
  NEVER_RUN = %w[NoCoverage Ignored CompileError].freeze
  private_constant(:LINE, :NEVER_RUN)

  def ended(*flags)
    shared_run("sample_project", "--green-rabbit-test-only", "--reporters", "clear-text,json", *flags)
  end

  def whole
    shared_run("sample_project", "--reporters", "json")
  end

  def whole_statuses
    whole.report["files"].values.flat_map { |file| file["mutants"].map { |red_rabbit| red_rabbit["status"] } }
  end

  def test_the_minimum_counts_what_a_whole_run_finds_with_no_controls_and_what_it_runs_through_the_poka_yokes
    counts = [whole_statuses.count("NoCoverage"), whole_statuses.count { |status| !NEVER_RUN.include?(status) }]
    outcome = ended

    assert_equal([0, counts], [outcome.status, outcome.out.match(LINE).captures.map { |count| Integer(count) }])
    refute_includes(counts, 0)
  end

  def test_the_log_lists_each_red_rabbit_with_no_controls_and_no_other
    listed = ended.out.scan(/^\[(\w+)\]/).flatten

    assert_equal(["NoControls"] * whole_statuses.count("NoCoverage"), listed)
  end

  def test_a_minimum_over_andon_pulls_the_andon_cord_with_a_line_that_says_at_least
    outcome = ended("--andon", "0")

    assert_equal(1, outcome.status)
    assert_match(/^Andon cord pulled: the miss rate, at least \d+\.\d\d%, is over 0% \(andon\)\.$/, outcome.err)
  end

  def test_the_run_writes_no_log_file_says_so_and_leaves_no_folder
    outcome = ended

    assert_includes(outcome.err, "As green-rabbit-test-only is on, pym didn't write the log of the json reporter.\n")
    assert_equal([nil, []], [outcome.report, outcome.leftovers])
  end
end
