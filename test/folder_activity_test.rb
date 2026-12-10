# frozen_string_literal: true

require_relative("support/folder_activity")
require_relative("test_helper")
require "tmpdir"

# Whether a watch on folders says they stalled only once nothing in them has
# changed for the seconds that it was made for.
class FolderActivityTest < Minitest::Test
  parallelize_me!

  # Seconds that no test waits for, which the tests sleep past.
  SECONDS = 0.1
  private_constant(:SECONDS)

  def test_folders_that_nothing_changes_in_stall_after_the_seconds
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      watch = FolderActivity.new([folder], SECONDS)
      sleep(SECONDS * 2)

      assert_predicate(watch, :stalled?)
    end
  end

  def test_folders_stall_for_no_less_than_the_seconds
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      refute_predicate(FolderActivity.new([folder], 60), :stalled?)
    end
  end

  def test_a_file_made_in_one_of_the_folders_ends_the_stall
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      watch = FolderActivity.new([File.join(folder, "none"), folder], SECONDS)
      sleep(SECONDS * 2)
      File.write(File.join(folder, "made"), "")

      refute_predicate(watch, :stalled?)
    end
  end

  def test_a_file_changed_in_a_folder_ends_the_stall
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      file = File.join(folder, "made")
      File.write(file, "")
      watch = FolderActivity.new([folder], SECONDS)
      sleep(SECONDS * 2)
      File.utime(Time.now + 60, Time.now + 60, file)

      refute_predicate(watch, :stalled?)
    end
  end

  def test_the_stall_counts_from_the_last_change
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      watch = FolderActivity.new([folder], SECONDS)
      sleep(SECONDS * 2)
      File.write(File.join(folder, "made"), "")
      watch.stalled?
      sleep(SECONDS * 2)

      assert_predicate(watch, :stalled?)
    end
  end

  def test_the_watch_keeps_only_the_last_changes_it_saw
    Dir.mktmpdir("pym-folder-activity-") do |folder|
      watch = FolderActivity.new([folder], SECONDS)
      7.times do |index|
        make_dated(File.join(folder, "made#{index}"), index)
        watch.stalled?
      end

      assert_equal(5, watch.changes.size)
      assert_match(%r{\A\d\.\d s: entries 8, newest #{File.basename(folder)}/made6\z}, watch.changes.last)
      assert_equal(8, watch.entry_count)
    end
  end

  # Dir.mktmpdir leaves brackets and braces out of the name it makes, so the
  # test makes the folder inside one.
  def test_a_folder_whose_name_a_glob_reads_as_a_pattern_is_watched_by_that_name
    Dir.mktmpdir("pym-folder-activity-") do |parent|
      folder = File.join(parent, "[x]{y}")
      Dir.mkdir(folder)
      File.write(File.join(folder, "made"), "")

      assert_equal(2, FolderActivity.new([folder], SECONDS).entry_count)
    end
  end

  # Windows gives files made within the same few milliseconds the same
  # modification time, so each file gets a time of its own, a second later
  # than the one before.
  private def make_dated(file, index)
    File.write(file, "")
    File.utime(Time.now + index + 1, Time.now + index + 1, file)
  end
end
