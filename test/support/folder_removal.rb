# frozen_string_literal: true

require_relative("../fixtures/polling")
require_relative("../test_helper")
require_relative("run_limits")
require "fileutils"
require "tmpdir"

# The deletion of a folder that a run of `pym verify` used, once the test has
# ended the run's processes. Windows refuses to delete a file that a process
# has open, and a process that was killed or has ended keeps its files open for
# a moment more: a deletion right after a kill got EACCES on the lock files of
# processes that had ended, for some 60 milliseconds on an idle computer, and
# a busy one takes longer. So the deletion looks again until the RunLimits'
# ending seconds have passed, less those in which the disk kept the tests
# waiting (see DiskWaits), and a refusal that outlasts them is the test's
# error.
module FolderRemoval
  # Gives the value of the block, which gets a new temporary folder named after
  # +prefix+, and deletes the folder after it.
  def self.temporary(prefix)
    folder = Dir.mktmpdir(prefix)
    yield(folder)
  ensure
    remove(folder) if folder
  end

  # The folder is deleted with +files+, which a test gives a stand-in for
  # FileUtils, and the seconds leave out those of +waits+.
  def self.remove(folder, files: FileUtils, seconds: RunLimits::ENDING_SECONDS, waits: DiskWaits.suite)
    clock = waits.method(:counted)
    # The wait has a bound of its own, so the test's bound stops for it.
    TimeBound.unbounded { Polling.within(seconds, clock:) { removed?(folder, files) } } || files.remove_entry(folder)
  end

  def self.removed?(folder, files)
    files.remove_entry(folder)
    true
  rescue Errno::EACCES
    false
  end
  private_class_method(:removed?)
end
