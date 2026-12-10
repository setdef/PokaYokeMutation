# frozen_string_literal: true

require_relative("fixtures/polling")
require_relative("support/manual_clock")
require_relative("test_helper")
require "tmpdir"

# Whether DiskWaits adds up the seconds that its writes wait for the disk,
# with a write that still waits, and leaves them out of the seconds it counts.
class DiskWaitsTest < Minitest::Test
  parallelize_me!

  def test_the_seconds_that_a_write_waits_for_the_disk_dont_count
    wall = ManualClock.new
    waits = DiskWaits.new("folder", wall:, write: -> (_) { wall.advance(40) })
    first = waits.counted
    2.times { waits.write }
    wall.advance(1)

    assert_equal([1.0, 80.0], [waits.counted - first, waits.seconds])
  end

  def test_a_write_that_still_waits_counts_up_to_now
    wall = ManualClock.new
    seen = nil
    waits = DiskWaits.new("folder", wall:, write: -> (_) { wall.advance(3).then { seen = waits.counted } })
    waits.write

    assert_in_delta(0.0, seen)
  end

  def test_each_write_goes_to_the_folder
    written = []
    DiskWaits.new("folder", write: -> (folder) { written << folder }).write

    assert_equal(["folder"], written)
  end

  def test_a_write_to_the_disk_leaves_the_folder_as_it_was
    Dir.mktmpdir("pym-disk-waits-") do |folder|
      File.write(File.join(folder, "made"), "")
      DiskWaits.new(folder).write

      assert_equal(["made"], Dir.children(folder))
    end
  end

  def test_a_folder_that_cant_be_written_in_waits_only_for_the_attempt
    Dir.mktmpdir("pym-disk-waits-") do |folder|
      waits = DiskWaits.new(File.join(folder, "none"), wall: ManualClock.new(5))
      waits.write

      assert_in_delta(5.0, waits.counted)
    end
  end

  def test_the_suite_writes_in_the_temporary_folder_while_the_tests_run
    waits = DiskWaits.suite

    assert_same(waits, DiskWaits.suite)
    assert(Polling.within?(5) { waits.seconds.positive? }, "No write of the suite's has finished.")
  end
end
