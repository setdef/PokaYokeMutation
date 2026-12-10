# frozen_string_literal: true

require_relative("../fixtures/pym_paths")
require_relative("../support/incremental_runs")
require_relative("../test_helper")
require "json"

# Runs `pym verify --incremental` as a user runs it, on the project in
# test/fixtures/stopped_project, and stops it with a Ctrl-C at a terminal, or
# at a console on Windows, while one red rabbit test waits for the signal,
# after other red rabbit tests have ended. The next verification, with nothing
# changed, runs through the poka-yokes only the red rabbits whose results the
# stopped one didn't store, and ends with the statuses that a verification of
# every red rabbit gives.
class EndToEndIncrementalStopTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  PROJECT = "stopped_project"
  STORE = File.join("reports", "pym-incremental.json")
  # Stands in for a terminal: it types Ctrl-C once the waiting run has
  # written the file `loading`, and writes how `pym` ended.
  HOST = File.expand_path("../fixtures/console_ctrl_c/pym_host.rb", __dir__)
  KEPT = /^Stored in .* the results of \d+ red rabbits? that pym ran through your poka-yokes before /
  RESUMED = /: none of the files, options, or Ruby that the stored results rest on .* for these red rabbits\.$/
  private_constant(:PROJECT, :STORE, :HOST, :KEPT, :RESUMED)

  # How the stopped verification ended, as the stand-in for a terminal wrote
  # it, what `pym` wrote to standard error, and the IDs of the red rabbits whose
  # results it stored, as the report gives them.
  Stopped = Data.define(:outcome, :err, :ids) do
    # Its outcome, and whether it said that it stored results.
    def told
      [outcome, err.match?(KEPT)]
    end
  end
  private_constant(:Stopped)

  def test_a_run_after_a_ctrl_c_runs_only_the_red_rabbits_that_the_stopped_run_did_not_finish_through_the_poka_yokes
    in_project(PROJECT) do |root, beats|
      stopped = stopped(root, beats)
      resumed = incremental(root, beats)
      full = every_red_rabbit(root, beats)

      assert_equal([[130, true, false], true], stopped.told, stopped.err)
      assert_equal(*reuse(stopped, resumed, full), resumed.err)
      assert_equal([full.statuses, true], [resumed.statuses, resumed.err.match?(RESUMED)], resumed.err)
    end
  end

  # The red rabbits whose results the stopped verification stored and the
  # others of a verification of every red rabbit, and the red rabbits whose
  # results the resumed one reused and the others that it ran through the
  # poka-yokes, each sorted. Neither part may be empty.
  def reuse(stopped, resumed, full)
    split = [split(full.ran, stopped.ids), split(resumed.ran, resumed.reused)]

    assert(split.flatten(1).none?(&:empty?), "The stopped run stored none or all of the results: #{split}")
    split
  end

  # `kept` and the rest of `all`, each sorted.
  def split(all, kept)
    [kept.sort, (all - kept).sort]
  end

  # Runs the command in `root` through the stand-in for a terminal, while
  # the file `hold` makes one red rabbit test wait.
  def stopped(root, beats)
    hold = File.join(root, "hold")
    File.write(hold, "")
    command = [*PymPaths::RUBY, HOST, root, *requiring([]), "--incremental", "--reporters", "json"]
    ChildRun.capture3_in(root, command_environment(Dir.tmpdir), command, beats:)
    File.delete(hold)
    outcome, err = %w[outcome stderr].map { |name| File.read(File.join(root, name)) }
    Stopped.new(outcome: JSON.parse(outcome), err:, ids: stored_ids(root))
  end

  def stored_ids(root)
    results = JSON.parse(File.read(File.join(root, STORE)))["results"]
    results.map { |stored| stored["result"]["red_rabbit"]["id"].to_s }
  end

  # A verification of every red rabbit, once the stored results are gone.
  def every_red_rabbit(root, beats)
    File.delete(File.join(root, STORE))
    incremental(root, beats)
  end
end
