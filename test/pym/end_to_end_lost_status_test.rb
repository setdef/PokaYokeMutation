# frozen_string_literal: true

require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on a project whose test helper makes
# Ruby lose the status of every child of the parent that forks. The green
# rabbit test is the first child, so `pym` stops there, with status 2, says
# what to change in the project, and writes no bug report. Where the system
# has no fork, there is no such parent, and Ruby has no `SIGCHLD` to ignore.
class EndToEndLostStatusTest < Minitest::Test
  include WholeRuns

  parallelize_me!

  FORKS = Process.respond_to?(:fork)
  # Whether the message says what to remove, which only a parent that forks
  # can say.
  LOST = "Remove it from the code that the poka-yokes load"
  private_constant(:FORKS, :LOST)

  def test_a_test_helper_that_ignores_sigchld_stops_the_run_and_says_what_to_remove
    outcome = run_in_copy("sigchld_ignored_project")

    assert_equal([2, "", FORKS], [outcome.status, outcome.out, outcome.err.include?(LOST)])
    refute_bug_report(outcome.err)
  end
end
