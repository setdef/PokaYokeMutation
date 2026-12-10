# frozen_string_literal: true

require_relative("support/manual_clock")
require_relative("support/run_progress")
require_relative("test_helper")
require "tmpdir"

# What a RunProgress gives as the reason to end a run: none while the run
# makes files, a stall once it has made none for the stalled seconds, and a
# ceiling once it has gone on for too long, whatever it makes.
class RunProgressTest < Minitest::Test
  parallelize_me!

  # Seconds that no test waits for, which the tests sleep past.
  SECONDS = 0.5
  # Waits of a disk that never keeps the tests waiting, for the tests that
  # sleep real seconds and count them, which a busy disk would cut short.
  NO_WAITS = DiskWaits.new(nil)
  private_constant(:SECONDS, :NO_WAITS)

  def test_a_run_that_has_made_nothing_for_the_stalled_seconds_has_stalled
    Dir.mktmpdir("pym-run-progress-") do |folder|
      progress = RunProgress.new([folder], stalled: SECONDS, waits: NO_WAITS)
      sleep(SECONDS * 2)

      assert_includes(progress.reason, "The run made nothing in its folders for #{SECONDS} seconds.")
    end
  end

  def test_a_run_that_makes_files_has_no_reason_to_end
    Dir.mktmpdir("pym-run-progress-") do |folder|
      progress = RunProgress.new([folder], stalled: SECONDS, waits: NO_WAITS)
      sleep(SECONDS * 2)
      File.write(File.join(folder, "made"), "")

      assert_nil(progress.reason)
    end
  end

  def test_a_run_that_has_gone_on_for_the_ceiling_ends_though_it_makes_files
    Dir.mktmpdir("pym-run-progress-") do |folder|
      progress = RunProgress.new([folder], stalled: 60, ceiling: SECONDS, waits: NO_WAITS)
      sleep(SECONDS * 2)
      File.write(File.join(folder, "made"), "")

      assert_includes(progress.reason, "The run was still going after #{SECONDS} seconds.")
    end
  end

  def test_the_reason_says_how_long_the_run_went_and_how_long_its_folders_were_quiet
    Dir.mktmpdir("pym-run-progress-") do |folder|
      progress = RunProgress.new([folder], stalled: SECONDS, waits: NO_WAITS)
      sleep(SECONDS * 2)

      assert_match(
        /The run had gone 1\.\d seconds, and nothing in its folders had changed for 1\.\d seconds\./,
        progress.reason
      )
    end
  end

  def test_the_reason_says_what_the_folders_held_and_the_last_changes
    Dir.mktmpdir("pym-run-progress-") do |folder|
      progress = RunProgress.new([folder], stalled: SECONDS, waits: NO_WAITS)
      File.write(File.join(folder, "made"), "")
      progress.reason
      sleep(SECONDS * 2)
      reason = progress.reason

      assert_includes(reason, "Its folders held 2 entries.")
      assert_match(/^  0\.0 s: entries 1, newest none$/, reason)
      assert_match(%r{^  \d\.\d s: entries 2, newest #{File.basename(folder)}/made$}, reason)
    end
  end

  def test_the_seconds_that_the_disk_keeps_a_write_waiting_count_toward_neither_bound
    Dir.mktmpdir("pym-run-progress-") do |folder|
      wall = ManualClock.new
      waits = DiskWaits.new(folder, wall:, write: -> (_) { wall.advance(60) })
      progress = RunProgress.new([folder], stalled: 45, ceiling: 45, waits:)
      waits.write
      wall.advance(1)

      assert_nil(progress.reason)
    end
  end

  def test_the_reason_says_how_long_the_test_waited_for_the_disk
    Dir.mktmpdir("pym-run-progress-") do |folder|
      assert_includes(
        progress_after_two_writes(folder).reason,
        "Neither counts the 4.0 seconds that a synced write in the temporary folder waited for the disk."
      )
    end
  end

  def test_a_wait_that_the_run_ends_fails_with_what_it_waited_for_the_reason_and_what_it_saw
    Dir.mktmpdir("pym-run-progress-") do |folder|
      error = assert_raises(RunProgress::Ended) { wait_in(folder) }
      lines = error.message.lines.map(&:chomp)

      assert_equal(["Nothing came.", "The run made nothing in its folders for #{SECONDS} seconds."], lines.first(2))
      assert_equal("Two processes ran.", lines.last)
    end
  end

  def test_a_wait_gives_the_value_that_its_block_gives
    assert_equal(:found, RunProgress.progressing([], "Nothing came.") { :found })
  end

  # The progress of a run in +folder+ that has gone 46 seconds, through two
  # writes that each waited two seconds for the disk, after one that waited
  # before the run began.
  private def progress_after_two_writes(folder)
    wall = ManualClock.new
    waits = DiskWaits.new(folder, wall:, write: -> (_) { wall.advance(2) })
    waits.write
    RunProgress.new([folder], stalled: 45, waits:).tap do
      2.times { waits.write }
      wall.advance(46)
    end
  end

  private def wait_in(folder)
    seen = -> { "Two processes ran." }
    RunProgress.progressing([folder], "Nothing came.", seen:, stalled: SECONDS, waits: NO_WAITS) { false }
  end
end
