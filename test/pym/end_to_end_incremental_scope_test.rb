# frozen_string_literal: true

require_relative("../support/incremental_runs")
require_relative("../test_helper")

# Runs `pym verify --incremental` as a user runs it, in a copy of a project
# with two files in scope: once over both, once with a scope that holds one of
# them, and once over both again. The verification of one file keeps the
# results of the verification of both for the one after it, and with force it
# has that one run the red rabbits of its file through the poka-yokes again.
class EndToEndIncrementalScopeTest < Minitest::Test
  include IncrementalRuns

  parallelize_me!

  PROJECT = "shelf_project"
  PRICE = "lib/price.rb"
  SHELF = "lib/shelf.rb"
  TIME = '\d{4}-\d\d-\d\d \d\d:\d\d:\d\d UTC'
  UNCHANGED = /^Reusing the stored results of \d+ red rabbits from the verification of #{TIME}: none of the files/
  private_constant(:PROJECT, :PRICE, :SHELF, :TIME, :UNCHANGED)

  # The runs over both files, over PRICE alone with `flags`, and over both
  # again, in one copy of the project.
  def three_runs(*flags)
    in_project(PROJECT) do |root, beats|
      [incremental(root, beats), incremental(root, beats, flags: [*flags, "--scope", PRICE]), incremental(root, beats)]
    end
  end

  def test_a_run_over_fewer_files_runs_their_red_rabbits_and_the_run_over_all_after_it_reuses_every_result
    whole, narrow, again = three_runs

    assert_equal([[PRICE], []], [narrow.report["files"].keys, narrow.reused], narrow.err)
    assert_includes(narrow.err, ": the options that the results rest on changed since the verification of ")
    assert_equal([true, whole.statuses, whole.ran], [UNCHANGED.match?(again.err), again.statuses, again.reused])
  end

  def test_after_a_run_with_force_over_fewer_files_the_run_over_all_runs_their_red_rabbits_through_the_poka_yokes_again
    whole, _forced, again = three_runs("--force")
    shelf = whole.ran & whole.of(SHELF)

    assert_includes(again.err, "but the file doesn't hold results for these red rabbits.")
    assert_equal([whole.statuses, shelf], [again.statuses, again.reused], again.err)
    refute_empty(whole.ran & whole.of(PRICE))
  end
end
