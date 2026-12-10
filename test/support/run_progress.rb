# frozen_string_literal: true

require_relative("../test_helper")
require_relative("folder_activity")
require_relative("run_limits")

# Whether a run that a test waits for is making progress, in place of how
# long it has taken, which on a busy computer says nothing of whether the run
# works: a run is over when it has made nothing in its folders for the
# RunLimits' stalled seconds, or has gone on for their ceiling. Neither
# counts the seconds in which the disk kept the run waiting (see DiskWaits).
class RunProgress
  # The failure of a wait that ended because the run gave a reason to stop.
  class Ended < Minitest::Assertion
  end

  # A true value that the block gives, looking every 50 milliseconds. Once
  # the progress of the run in +folders+ gives a reason to stop, the wait
  # fails with Ended. Its message holds +waiting_for+, which says what the
  # wait was for, then the reason, then what the optional +seen+ callable
  # gives. The +bounds+ are the stalled and ceiling seconds, which a test of
  # the wait gives fewer, and the disk's waits, which neither counts.
  def self.progressing(folders, waiting_for, seen: nil, **bounds)
    progress = new(folders, **bounds)
    until (found = yield)
      reason = progress.reason
      raise(Ended, [waiting_for, reason, seen&.call].compact.join("\n")) if reason

      sleep(0.05)
    end
    found
  end

  # It leaves out the seconds of +waits+, the DiskWaits of the suite unless a
  # test gives others.
  def initialize(
    folders,
    stalled: RunLimits::STALLED_SECONDS,
    ceiling: RunLimits::CEILING_SECONDS,
    waits: DiskWaits.suite
  )
    @waits = waits
    @waited = waits.seconds
    @activity = FolderActivity.new(folders, stalled, clock: waits.method(:counted))
    @stalled = stalled
    @ceiling = ceiling
    @began = now
    @ends = @began + ceiling
  end

  # Why the run should end, or nil: the bound that it passed, how long the run
  # had gone, how long ago its folders last changed, and what they held.
  def reason
    stalled = @activity.stalled?
    bound = bound_passed(stalled)
    "#{bound}\n#{state}" if bound
  end

  private def bound_passed(stalled)
    return "The run was still going after #{@ceiling} seconds." if now > @ends

    "The run made nothing in its folders for #{@stalled} seconds." if stalled
  end

  private def state
    [
      "The run had gone #{seconds(now - @began)} seconds, " \
        "and nothing in its folders had changed for #{seconds(@activity.quiet_seconds)} seconds. " \
        "Neither counts the #{seconds(@waits.seconds - @waited)} seconds that a synced write in the temporary " \
        "folder waited for the disk.",
      "Its folders held #{@activity.entry_count} entries. The last changes seen, with the seconds since the run began:",
      *@activity.changes.map { |line| "  #{line}" },
    ].join("\n")
  end

  private def seconds(value)
    format("%.1f", value)
  end

  private def now
    @waits.counted
  end
end
