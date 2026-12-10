# frozen_string_literal: true

require_relative("../test_helper")

# What processes make in some folders, which a test watches to tell a run
# that is slow from a run that has stopped: the files in the folders and when
# the newest changed differ whenever a process made or changed a file. The
# watch also keeps the last few differences it saw, for a test to say what
# the folders held when it gave up. It counts seconds on +clock+, a callable
# that gives them, which is the monotonic clock unless a caller gives another.
class FolderActivity
  # What the folders held at a look: how many entries (files, folders, and the
  # `.` that each folder has), the newest modification time of them, and the
  # path from its folder of the newest file or folder, which is not a `.`.
  Held = Data.define(:count, :time, :newest)
  Entry = Data.define(:path, :time)
  CHANGES_KEPT = 5
  private_constant(:Held, :Entry, :CHANGES_KEPT)

  # The seconds of the system's monotonic clock.
  MONOTONIC = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
  public_constant(:MONOTONIC)

  def initialize(folders, seconds, clock: MONOTONIC)
    @folders = folders
    @seconds = seconds
    @clock = clock
    @seen = made
    @began = @since = now
    @changes = [[0.0, @seen]]
  end

  def stalled?
    current = made
    note(current) unless current == @seen
    @seen = current
    quiet_seconds > @seconds
  end

  # How long ago the last look that saw a change was, in seconds.
  def quiet_seconds
    now - @since
  end

  # The entries that the folders held at the last look.
  def entry_count
    @seen.count
  end

  # The last changes that a look saw, oldest first, each as a line that says
  # how long after the watch began it was seen and what the folders held.
  def changes
    @changes.map do |at, held|
      "#{format('%.1f', at)} s: entries #{held.count}, newest #{held.newest || 'none'}"
    end
  end

  private def note(current)
    @since = now
    @changes = [*@changes.last(CHANGES_KEPT - 1), [@since - @began, current]]
  end

  private def made
    entries = @folders.flat_map { |folder| entries_in(folder) }
    Held.new(entries.size, entries.filter_map(&:time).max, newest_named(entries))
  end

  private def entries_in(folder)
    Dir.glob(File.join(folder, "**", "*"), File::FNM_DOTMATCH).map do |file|
      Entry.new(File.join(File.basename(folder), file.delete_prefix(folder)), changed_at(file))
    end
  end

  # The path of the entry that changed last, leaving out the `.` of each
  # folder, whose time moves with every file made in it.
  private def newest_named(entries)
    named = entries.reject { |entry| entry.time.nil? || File.basename(entry.path) == "." }
    named.max_by(&:time)&.path
  end

  private def changed_at(file)
    File.mtime(file)
  rescue SystemCallError
    nil
  end

  private def now
    @clock.call
  end
end
