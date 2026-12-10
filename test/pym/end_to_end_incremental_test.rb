# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../test_helper")

# Runs `pym verify --incremental` as a user runs it, several times in one
# copy of a project whose one poka-yoke writes a file each time it runs, so the
# files count the green rabbit test and every red rabbit test. A verification
# after one that stored its results, with nothing changed between them, runs
# the green rabbit test alone and reports the stored statuses, and one after a
# change runs every red rabbit through the poka-yoke again.
class EndToEndIncrementalTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  PROJECT = "worker_project"
  STORE = File.join("reports", "pym-incremental.json")
  FIRST = "Running every red rabbit through your poka-yokes, and storing the results in #{STORE}: no results are " \
    "stored there yet.".freeze
  REUSED = /^Reusing the stored results of \d+ red rabbits from the verification of \d{4}-\d\d-\d\d \d\d:\d\d:\d\d UTC/
  private_constant(:PROJECT, :STORE, :FIRST, :REUSED)

  def test_a_second_run_with_nothing_changed_runs_no_red_rabbit_and_reports_the_stored_statuses_as_reused
    in_project(PROJECT) do |root, beats|
      first = incremental(root, beats)
      second = incremental(root, beats)

      assert_equal([true, true, 1], [first.err.include?(FIRST), first.test_runs > 1, second.test_runs], second.err)
      assert_equal([first.statuses, first.ran], [second.statuses, second.reused])
      assert_match(REUSED, second.err)
    end
  end

  def test_a_run_after_a_change_to_a_file_in_scope_runs_every_red_rabbit_through_the_poka_yokes_again
    in_project(PROJECT) do |root, beats|
      incremental(root, beats)
      File.write(File.join(root, "lib", "stock.rb"), "#{File.read(File.join(root, 'lib', 'stock.rb'))}\n")
      changed = incremental(root, beats)

      assert_equal([true, []], [changed.test_runs > 1, changed.reused])
      assert_match(/storing the results in #{Regexp.escape(STORE)}: the files in scope changed since/o, changed.err)
    end
  end

  def test_a_run_with_force_runs_every_red_rabbit_through_the_poka_yokes_again_and_the_next_run_reuses_what_it_stored
    in_project(PROJECT) do |root, beats|
      first = incremental(root, beats)
      forced = incremental(root, beats, flags: ["--force"])
      after = incremental(root, beats)

      assert_equal([true, [], 1], [forced.test_runs > 1, forced.reused, after.test_runs], forced.err)
      assert_includes(forced.err, "storing the results in #{STORE}: force is true.")
      assert_equal([first.statuses, forced.ran], [after.statuses, after.reused])
    end
  end

  def test_a_run_after_a_change_to_a_file_that_the_poka_yokes_loaded_runs_every_red_rabbit_through_the_poka_yokes_again
    in_project(PROJECT) do |root, beats|
      incremental(root, beats)
      helper = File.join(root, "test", "test_helper.rb")
      File.write(helper, "#{File.read(helper)}# A change that no mutant is in.\n")
      changed = incremental(root, beats)

      assert_equal([true, []], [changed.test_runs > 1, changed.reused])
      assert_match(/: the files that the poka-yokes loaded changed since the verification of /, changed.err)
    end
  end
end
