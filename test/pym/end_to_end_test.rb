# frozen_string_literal: true

require_relative("../report_schema")
require_relative("../support/child_processes")
require_relative("../support/child_run")
require_relative("../support/folder_removal")
require_relative("../support/whole_runs")
require_relative("../test_helper")
require "tmpdir"

# Runs `pym verify` as a user runs it, in a fresh process, on the sample
# project in test/fixtures/sample_project, which is built so that its
# verification holds a red rabbit of each status. Where the system has no
# fork, as on Windows, the green rabbit test and every red rabbit test go
# through fresh processes, and a verification with fork taken out checks that
# each red rabbit gets the status that a forked red rabbit test gives it, on
# every system.
class EndToEndTest < Minitest::Test
  include ChildProcesses
  include ReportSchema
  include WholeRuns

  parallelize_me!

  SAMPLE = "sample_project"
  HELD = "held_run"
  FORKS = Process.respond_to?(:fork)
  # Each red rabbit that the sample is built to give, by its file, line, language construct,
  # and replacement, with its status in the JSON log and whether it is static. The
  # verification holds other red rabbits as well, whose statuses the test doesn't check.
  BUILT = {
    ["lib/shop/price.rb", 9, "ArithmeticOperator", "price - tax"] => ["Killed", false],
    ["lib/shop/price.rb", 13, "EqualityOperator", "age > 65"] => ["Survived", false],
    ["lib/shop/refund.rb", 7, "ArithmeticOperator", "price / 2"] => ["NoCoverage", false],
    ["lib/shop/countdown.rb", 8, "AssignmentOperator", "count += 1"] => ["Timeout", false],
    ["lib/shop/basket.rb", 13, "AssignmentOperator", "@total -= price"] => ["Killed", false],
    ["lib/shop/greeting.rb", 6, "StringLiteral", '""'] => ["Killed", true],
  }.freeze
  STOPPED_BY_TERM = "Stopping (TERM): ending the verification's processes and deleting its temporary files. " \
    "Send TERM again to leave the files.\nStopped by TERM.\n"
  private_constant(:SAMPLE, :HELD, :FORKS, :BUILT, :STOPPED_BY_TERM)

  def pym(*flags, temporary: nil)
    run_in_copy(SAMPLE, *flags, temporary:)
  end

  def passing
    shared_run(SAMPLE, "--andon", "50")
  end

  # The run of the sample at or below andon where Ruby has no fork,
  # which the tests share. Where the system has no fork, it is the same run
  # as `passing`, so the system runs the sample once for both.
  def passing_without_fork
    shared_run(SAMPLE, "--andon", "50", requires: FORKS ? [WITHOUT_FORK] : [])
  end

  def built_red_rabbits(report)
    found = report["files"].flat_map { |file, entry| entry["mutants"].map { |red_rabbit| keyed(file, red_rabbit) } }
    found.to_h.slice(*BUILT.keys)
  end

  def keyed(file, red_rabbit)
    key = [file, red_rabbit.dig("location", "start", "line"), red_rabbit["mutatorName"], red_rabbit["replacement"]]
    [key, [red_rabbit["status"], red_rabbit["static"]]]
  end

  def assert_reported(outcome)
    report = outcome.report

    assert_valid_report(report)
    assert_equal([0, BUILT, true], [outcome.status, built_red_rabbits(report), outcome.out.include?("All files")])
  end

  def test_a_run_reports_each_status_the_sample_is_built_to_give_and_passes_at_or_below_andon
    assert_reported(passing)
  end

  def test_a_run_where_ruby_has_no_fork_gives_each_red_rabbit_its_status_and_leaves_no_temporary_file
    outcome = passing_without_fork

    assert_reported(outcome)
    assert_empty(outcome.leftovers)
  end

  # A verification of one file's red rabbits has a miss rate over andon, and
  # holds no red rabbit whose poka-yokes run past the time limit and run again,
  # and no static red rabbit to run through the poka-yokes after the others.
  def test_a_run_whose_miss_rate_is_over_andon_exits_with_status_one
    outcome = pym("--scope", "lib/shop/price.rb", "--andon", "0", "--log-level", "warn")

    said = "Andon cord pulled: the miss rate, 33.33%, is over 0% (andon).\n"

    assert_equal([1, said], [outcome.status, outcome.err])
  end

  # Where the system has no fork, no fork parent exists, so the test checks
  # only that a run leaves nothing in the temporary folder.
  def test_a_terminate_signal_ends_the_run_and_leaves_no_cache_and_no_fork_parent
    FORKS ? assert_terminated : assert_equal([0, []], passing_without_fork.to_h.values_at(:status, :leftovers))
  end

  def assert_terminated
    FolderRemoval.temporary("pym-end-to-end-temporary-") do |temporary|
      status, err, parent = terminated(temporary)

      assert_equal([143, STOPPED_BY_TERM, []], [status, err, Dir.children(temporary)])
      refute(listed_running?(parent), "The fork parent #{parent.inspect} is still running.")
    end
  end

  # Starts the command in a copy of the sample that holds the run open, sends
  # it TERM once the fork parent has started, and gives how it ended, and the
  # fork parent's process ID. Nothing but the TERM ends the run, so it can't
  # end before the test sends it. Ruby can wait only for its own children, and
  # the command started the fork parent, so the system's list tells whether it
  # is still running.
  private def terminated(temporary)
    in_copy([SAMPLE, HELD]) do |root|
      File.mkfifo(File.join(root, "hold"))
      ChildRun.popen3(command_environment(temporary), *COMMAND, chdir: root) do |stdin, _out, err, waiter|
        stdin.close
        sleep(0.01) until (parent = fork_parent_of(waiter.pid)) || !waiter.alive?
        Process.kill("TERM", waiter.pid)
        [waiter.value.exitstatus, err.read, parent]
      end
    end
  end

  private def fork_parent_of(pid)
    children = listed_processes.select { |process| process[:parent] == pid }
    parent = children.find { |process| process[:command].include?("fork-parent") }
    parent&.fetch(:pid)
  end
end
